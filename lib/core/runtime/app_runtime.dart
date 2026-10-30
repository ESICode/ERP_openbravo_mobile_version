import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../lifecycle/session_reset.dart';
import '../network/credential_store.dart';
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
    required this.initialThemeMode,
    this.cookieJar,
  });

  final Dio dio;
  final CredentialStore credentials;
  final KeyValueStore keyValueStore;
  final SecureStore secureStore;
  final SessionReset sessionReset;

  /// Theme read from disk during bootstrap, so the first frame is already
  /// correct. Falls back to [ThemeMode.system] on a fresh install.
  final ThemeMode initialThemeMode;

  /// Null on web, where the browser owns cookies.
  final CookieJar? cookieJar;
}

final appRuntimeProvider = Provider<AppRuntime>(
  (ref) => throw UnimplementedError(
    'appRuntimeProvider must be overridden during bootstrap.',
  ),
);
