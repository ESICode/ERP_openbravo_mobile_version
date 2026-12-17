import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../lifecycle/session_reset.dart';
import '../network/credential_store.dart';
import '../network/network_status.dart';
import '../storage/app_database.dart';
import '../storage/key_value_store.dart';
import '../storage/secure_store.dart';

/// Everything that must exist before the first frame.
///
/// Built once during bootstrap and injected through a provider override, which
/// keeps every other provider synchronous. Only genuine app-lifetime
/// infrastructure belongs here — features must never reach into it directly.
class AppRuntime {
  const AppRuntime({
    required this.dio,
    required this.credentials,
    required this.keyValueStore,
    required this.secureStore,
    required this.sessionReset,
    required this.database,
    required this.networkStatus,
    this.cookieJar,
  });

  final Dio dio;
  final CredentialStore credentials;
  final KeyValueStore keyValueStore;
  final SecureStore secureStore;
  final SessionReset sessionReset;

  /// Local SQLite cache. Never required for the app to start.
  final AppDatabase database;

  /// Connectivity gate shared by every HTTP client.
  final NetworkStatus networkStatus;

  /// Null on web, where the browser owns cookies.
  final CookieJar? cookieJar;
}

final appRuntimeProvider = Provider<AppRuntime>(
  (ref) => throw UnimplementedError(
    'appRuntimeProvider must be overridden during bootstrap.',
  ),
);
