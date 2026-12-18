import 'package:cookie_jar/cookie_jar.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../core/config/api_facade.dart';
import '../core/config/env.dart';
import '../core/lifecycle/session_reset.dart';
import '../core/logging/app_log.dart';
import '../core/network/api_client.dart';
import '../core/network/credential_store.dart';
import '../core/network/network_status.dart';
import '../core/network/reachability_probe.dart';
import '../core/runtime/app_runtime.dart';
import '../core/storage/app_database.dart';
import '../core/storage/key_value_store.dart';
import '../core/storage/secure_store.dart';
import '../core/storage/storage_keys.dart';
import '../features/auth/presentation/state/auth_controller.dart';

/// A platform channel that never answers must not block the first frame.
const Duration _storageTimeout = Duration(seconds: 5);

/// Wires infrastructure once, before the first frame.
///
/// The first frame is the splash route and only needs the cookie directory.
/// The slower reads land after the first frame — the keystore via
/// [CredentialStore.ready], the session via the router's splash redirect.
Future<ProviderContainer> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  final keyValueStore = KeyValueStore();
  final secureStore = SecureStore();
  final credentials = CredentialStore();
  final database = AppDatabase(secureStore: secureStore);
  final networkStatus = ConnectivityNetworkStatus(
    // Wi-Fi can stay connected without internet or without a route to the
    // middleware. A short TCP check to the configured host catches that case
    // without requesting any API resource.
    probe: () => probeReachableHost(Env.apiBaseUrl),
  );

  final cookieJarFuture = _buildStartupCookieJar();

  // Keystore access is the slowest startup read and nothing on the first frame
  // needs it. AuthInterceptor awaits `credentials.ready`, so it is safe to let
  // this finish after `runApp`.
  credentials.awaitStartupLoad(_restoreCredentials(credentials, secureStore));

  try {
    await networkStatus.start().timeout(const Duration(seconds: 2));
  } on Object {
    // The connectivity check is a fast gate, never a startup blocker.
  }

  final cookieJar = await cookieJarFuture;

  late final ProviderContainer container;

  /// A `401` from any authenticated request must run the same flow as an
  /// explicit sign-out — clear every store and return to login — not just drop
  /// a cookie. Resolved lazily through the container so the network layer never
  /// has to know about the auth feature.
  Future<void> onUnauthorized() =>
      container.read(authControllerProvider.notifier).sessionExpired();

  final dio = buildDio(
    cookieJar: cookieJar,
    credentials: credentials,
    baseUrl: ApiFacade.erpBaseUrl,
    networkStatus: networkStatus,
    onUnauthorized: onUnauthorized,
  );

  final sessionReset = SessionReset(
    secureStore: secureStore,
    keyValueStore: keyValueStore,
    database: database,
    cookieJar: cookieJar,
  );

  final runtime = AppRuntime(
    dio: dio,
    credentials: credentials,
    keyValueStore: keyValueStore,
    secureStore: secureStore,
    sessionReset: sessionReset,
    database: database,
    networkStatus: networkStatus,
    cookieJar: cookieJar,
  );

  container = ProviderContainer(
    overrides: [appRuntimeProvider.overrideWithValue(runtime)],
  );

  // Deliberately not awaited. AuthController restores the local session when
  // the router first reads it; the router keeps the splash route up until that
  // resolves, so a signed-in user still never sees a login flash. Awaiting it
  // here would hold the native splash on screen for storage I/O.
  return container;
}

Future<CookieJar?> _buildStartupCookieJar() async {
  final supportPath = await _supportDirectoryPath();
  return _buildCookieJar(supportPath);
}

Future<String?> _supportDirectoryPath() async {
  if (kIsWeb) return null;
  try {
    final directory = await getApplicationSupportDirectory().timeout(
      _storageTimeout,
    );
    return directory.path;
  } on Object catch (error) {
    // Without a directory there is no cookie persistence, but the app must
    // still start rather than hang on the splash screen.
    AppLog.of('bootstrap').warning('support directory unavailable', error);
    return null;
  }
}

/// Session cookies are only meaningful on native platforms; the browser owns
/// cookies on web.
Future<CookieJar?> _buildCookieJar(String? supportPath) async {
  if (kIsWeb || supportPath == null) return null;
  try {
    return PersistCookieJar(
      storage: FileStorage('$supportPath/cookies'),
      // `JSESSIONID` usually has no Max-Age. Without this it would be dropped
      // on restart and the user would have to sign in again every launch.
      persistSession: true,
      ignoreExpires: false,
    );
  } on Object catch (error) {
    // Cookie persistence is an optimisation; losing it must not abort startup.
    AppLog.of('bootstrap').warning('cookie jar unavailable', error);
    return null;
  }
}

Future<void> _restoreCredentials(
  CredentialStore credentials,
  SecureStore secureStore,
) async {
  try {
    // All keys live in the same store; reading them together saves keystore
    // round-trips and halves the worst-case timeout.
    final values = await Future.wait<String?>([
      secureStore
          .read(StorageKeys.secureUsername)
          .timeout(_storageTimeout, onTimeout: () => null),
      secureStore
          .read(StorageKeys.securePassword)
          .timeout(_storageTimeout, onTimeout: () => null),
      secureStore
          .read(StorageKeys.secureToken)
          .timeout(_storageTimeout, onTimeout: () => null),
    ]);
    final username = values[0];
    final password = values[1];
    final token = values[2];
    if (token != null && token.isNotEmpty) {
      credentials.setToken(token);
    }
    if (username != null && password != null) {
      credentials.set(username: username, password: password);
      return;
    }
  } on Object catch (error) {
    // A broken keystore entry must not stop the app from opening; the user can
    // still sign in (and rewrite it) from the login screen.
    AppLog.of('bootstrap').warning('could not read saved credentials', error);
  }
  if (Env.hasStaticCredentials) {
    credentials.set(username: Env.username, password: Env.password);
  }
}
