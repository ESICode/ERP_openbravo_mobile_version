import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/env.dart';
import '../core/lifecycle/session_reset.dart';
import '../core/network/credential_store.dart';
import '../core/notifications/local_notification_service.dart';
import '../core/runtime/app_runtime.dart';
import '../core/services/download_history.dart';
import '../core/storage/app_database.dart';
import '../core/storage/key_value_store.dart';
import '../core/storage/response_cache.dart';
import '../core/storage/secure_store.dart';

/// App-wide accessors for the infrastructure built in `bootstrap.dart`.
///
/// Feature providers depend on these instead of building their own storage, so
/// there is exactly one cookie jar and one preferences handle.

final dioProvider = Provider<Dio>((ref) => ref.watch(appRuntimeProvider).dio);

final credentialStoreProvider = Provider<CredentialStore>(
  (ref) => ref.watch(appRuntimeProvider).credentials,
);

final keyValueStoreProvider = Provider<KeyValueStore>(
  (ref) => ref.watch(appRuntimeProvider).keyValueStore,
);

final secureStoreProvider = Provider<SecureStore>(
  (ref) => ref.watch(appRuntimeProvider).secureStore,
);

/// Encrypted on-device database for the signed-in account: local claims,
/// opportunities, payslips and the offline response cache.
final appDatabaseProvider = Provider<AppDatabase>(
  (ref) => ref.watch(appRuntimeProvider).database,
);

/// Encrypted per-account cache of GET responses for offline display.
final responseCacheProvider = Provider<ResponseCache>(
  (ref) => ResponseCache(ref.watch(appDatabaseProvider)),
);

final sessionResetProvider = Provider<SessionReset>(
  (ref) => ref.watch(appRuntimeProvider).sessionReset,
);

/// Local (on-device) notifications for the password-reset flow.
final localNotificationServiceProvider = Provider<LocalNotificationService>(
  (ref) => LocalNotificationService(),
);

/// Newest-first history of files saved through the app.
final downloadHistoryProvider = Provider<DownloadHistoryStore>(
  (ref) => DownloadHistoryStore(ref.watch(keyValueStoreProvider)),
);

/// True when the build was compiled with credentials, which lets the login
/// screen prefill the username during development.
final hasSeedCredentialsProvider = Provider<bool>(
  (ref) => Env.hasStaticCredentials,
);
