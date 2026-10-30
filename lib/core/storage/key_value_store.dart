import 'package:shared_preferences/shared_preferences.dart';

/// Thin wrapper over [SharedPreferencesAsync].
///
/// The rest of the app talks to this type, so swapping the backend later (for
/// example to DataStore-only or to a file on desktop) is a one-file change.
/// All methods are asynchronous because Android does not offer a safe
/// synchronous disk API — blocking the UI thread is an ANR.
class KeyValueStore {
  KeyValueStore([SharedPreferencesAsync? preferences])
    : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;

  Future<String?> getString(String key) => _preferences.getString(key);

  Future<void> setString(String key, String value) =>
      _preferences.setString(key, value);

  Future<bool?> getBool(String key) => _preferences.getBool(key);

  Future<void> setBool(String key, {required bool value}) =>
      _preferences.setBool(key, value);

  Future<void> remove(String key) => _preferences.remove(key);

  /// Removes every key that starts with [prefix].
  Future<void> removeWherePrefix(String prefix) async {
    final keys = await _preferences.getKeys();
    for (final key in keys.where((key) => key.startsWith(prefix))) {
      await _preferences.remove(key);
    }
  }

  Future<void> clear() => _preferences.clear();
}
