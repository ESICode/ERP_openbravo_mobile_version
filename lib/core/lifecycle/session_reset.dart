import 'dart:async';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:flutter/painting.dart';

import '../logging/app_log.dart';
import '../storage/app_database.dart';
import '../storage/key_value_store.dart';
import '../storage/secure_store.dart';
import '../storage/storage_keys.dart';

/// The single logout path.
///
/// Session material is spread across three independent stores; clearing only one
/// of them leaks the previous user's data to the next sign-in on the same
/// device. Every caller (logout button, expired session, account switch) must
/// go through here.
class SessionReset {
  SessionReset({
    required this.secureStore,
    required this.keyValueStore,
    required this.database,
    this.cookieJar,
  });

  final SecureStore secureStore;
  final KeyValueStore keyValueStore;

  /// Cached feature data that must not survive an account switch.
  final AppDatabase database;

  /// Null on web, where the browser owns cookies.
  final CookieJar? cookieJar;

  Future<void> run({bool deleteLocalData = false}) async {
    await cookieJar?.deleteAll();
    // Delete the credentials one by one: the database passphrase must survive
    // logout so locally-owned rows remain readable, unless the user explicitly
    // asked to erase this account's local data.
    await secureStore.delete(StorageKeys.secureUsername);
    await secureStore.delete(StorageKeys.securePassword);
    await secureStore.delete(StorageKeys.secureToken);
    await keyValueStore.removeWherePrefix(StorageKeys.sessionPrefix);
    // Cached feature data must not survive an account switch, but a broken or
    // missing SQLite plugin must not block sign-out either.
    try {
      await database.clearAll().timeout(const Duration(seconds: 5));
      if (deleteLocalData) {
        await database.deleteCurrentAccountData().timeout(
          const Duration(seconds: 5),
        );
      }
    } on Object {
      // Cache only.
    }

    // Decoded avatars live in memory only; without this they survive logout.
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();

    // Release builds filter `info` out, so no `kDebugMode` guard is needed.
    AppLog.of('session').info('cleared cookies and secure store');
  }
}
