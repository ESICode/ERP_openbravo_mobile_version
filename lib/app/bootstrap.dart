import 'package:cookie_jar/cookie_jar.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../core/config/env.dart';
import '../core/lifecycle/session_reset.dart';
import '../core/network/api_client.dart';
import '../core/network/credential_store.dart';
import '../core/runtime/app_runtime.dart';
import '../core/storage/key_value_store.dart';
import '../core/storage/secure_store.dart';
import '../core/storage/storage_keys.dart';
import '../features/auth/presentation/state/auth_controller.dart';
import 'theme/theme_controller.dart';

/// A platform channel that never answers must not block the first frame.
const Duration _storageTimeout = Duration(seconds: 5);

/// Wires infrastructure once, before the first frame.
///
/// The first frame is the splash route, so only what it renders is awaited:
/// the stored theme and the cookie directory. The slower reads start in
/// parallel and land after the first frame — the keystore via
/// [CredentialStore.ready], the session via the router's splash redirect.
Future<ProviderContainer> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  final keyValueStore = KeyValueStore();
  final secureStore = SecureStore();
  final credentials = CredentialStore();

  // Independent platform reads, started together so startup waits for the
  // slower one instead of the sum of both.
  final initialThemeModeFuture = _readInitialThemeMode(keyValueStore);
  final cookieJarFuture = _buildStartupCookieJar();

  // Keystore access is the slowest startup read and nothing on the first frame
  // needs it. AuthInterceptor awaits `credentials.ready`, so it is safe to let
  // this finish after `runApp`.
  credentials.awaitStartupLoad(_restoreCredentials(credentials, secureStore));

  final initialThemeMode = await initialThemeModeFuture;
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
    onUnauthorized: onUnauthorized,
  );

  final sessionReset = SessionReset(
    secureStore: secureStore,
    keyValueStore: keyValueStore,
    cookieJar: cookieJar,
  );

  final runtime = AppRuntime(
    dio: dio,
    credentials: credentials,
    keyValueStore: keyValueStore,
    secureStore: secureStore,
    sessionReset: sessionReset,
    initialThemeMode: initialThemeMode,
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

/// Reads the stored theme before the container exists, so the very first frame
/// already renders with the user's choice instead of flashing System.
Future<ThemeMode> _readInitialThemeMode(KeyValueStore keyValueStore) async {
  final raw = await keyValueStore
      .getString(StorageKeys.prefThemeMode)
      .timeout(_storageTimeout, onTimeout: () => null);
  return parseThemeMode(raw);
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
    debugPrint('bootstrap: support directory unavailable ($error).');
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
    debugPrint('bootstrap: cookie jar unavailable ($error).');
    return null;
  }
}

Future<void> _restoreCredentials(
  CredentialStore credentials,
  SecureStore secureStore,
) async {
  try {
    // Both keys live in the same store; reading them together saves one
    // keystore round-trip and halves the worst-case timeout.
    final values = await Future.wait<String?>([
      secureStore
          .read(StorageKeys.secureUsername)
          .timeout(_storageTimeout, onTimeout: () => null),
      secureStore
          .read(StorageKeys.securePassword)
          .timeout(_storageTimeout, onTimeout: () => null),
    ]);
    final username = values[0];
    final password = values[1];
    if (username != null && password != null) {
      credentials.set(username: username, password: password);
      return;
    }
  } on Object catch (error) {
    // A broken keystore entry must not stop the app from opening; the user can
    // still sign in (and rewrite it) from the login screen.
    debugPrint('bootstrap: could not read saved credentials ($error).');
  }
  if (Env.hasStaticCredentials) {
    credentials.set(username: Env.username, password: Env.password);
  }
}
