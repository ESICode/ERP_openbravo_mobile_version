import 'package:cookie_jar/cookie_jar.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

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
    this.cookieJar,
  });

  final SecureStore secureStore;
  final KeyValueStore keyValueStore;

  /// Null on web, where the browser owns cookies.
  final CookieJar? cookieJar;

  Future<void> run() async {
    await cookieJar?.deleteAll();
    await secureStore.deleteAll();
    await keyValueStore.removeWherePrefix(StorageKeys.sessionPrefix);

    // Decoded avatars live in memory only; without this they survive logout.
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();

    if (kDebugMode) {
      debugPrint('SessionReset: cleared cookies and secure store.');
    }
  }
}
