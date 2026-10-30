import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Keystore-backed storage for credentials.
///
/// On Android this is EncryptedSharedPreferences backed by the Android
/// Keystore; the keys never leave the device. Preferences would store the same
/// values as plain XML, so this type is the only place credentials may live.
class SecureStore {
  SecureStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  Future<String?> read(String key) => _storage.read(key: key);

  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  Future<void> delete(String key) => _storage.delete(key: key);

  Future<void> deleteAll() => _storage.deleteAll();
}
