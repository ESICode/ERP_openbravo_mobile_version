import '../../../../core/storage/key_value_store.dart';
import '../../../../core/storage/secure_store.dart';
import '../../../../core/storage/storage_keys.dart';
import '../../domain/entities/auth_session.dart';

/// Persists the session identity (preferences) and the credentials (keystore).
class AuthLocalDataSource {
  const AuthLocalDataSource({
    required KeyValueStore keyValueStore,
    required SecureStore secureStore,
  }) : _keyValueStore = keyValueStore,
       _secureStore = secureStore;

  final KeyValueStore _keyValueStore;
  final SecureStore _secureStore;

  Future<void> saveSession(AuthSession session) async {
    await _keyValueStore.setString(StorageKeys.sessionUserId, session.userId);
    await _keyValueStore.setString(
      StorageKeys.sessionUsername,
      session.username,
    );
    await _keyValueStore.setString(
      StorageKeys.sessionDisplayName,
      session.displayName,
    );
    final email = session.email;
    if (email != null && email.isNotEmpty) {
      await _keyValueStore.setString(StorageKeys.sessionEmail, email);
    } else {
      // Otherwise a previous account's email would linger.
      await _keyValueStore.remove(StorageKeys.sessionEmail);
    }
    if (session.organization != null) {
      await _keyValueStore.setString(
        StorageKeys.sessionOrganization,
        session.organization!,
      );
    } else {
      // Otherwise a previous account's organization would linger.
      await _keyValueStore.remove(StorageKeys.sessionOrganization);
    }
  }

  Future<AuthSession?> readSession() async {
    final id = await _keyValueStore.getString(StorageKeys.sessionUserId);
    if (id == null || id.isEmpty) return null;
    return AuthSession(
      userId: id,
      username:
          await _keyValueStore.getString(StorageKeys.sessionUsername) ?? '',
      displayName:
          await _keyValueStore.getString(StorageKeys.sessionDisplayName) ?? '',
      email: await _keyValueStore.getString(StorageKeys.sessionEmail),
      organization: await _keyValueStore.getString(
        StorageKeys.sessionOrganization,
      ),
    );
  }

  Future<void> saveCredentials({
    required String username,
    required String password,
  }) async {
    await _secureStore.write(StorageKeys.secureUsername, username);
    await _secureStore.write(StorageKeys.securePassword, password);
  }

  Future<({String username, String password})?> readCredentials() async {
    final username = await _secureStore.read(StorageKeys.secureUsername);
    final password = await _secureStore.read(StorageKeys.securePassword);
    if (username == null || password == null) return null;
    return (username: username, password: password);
  }

  Future<void> saveToken(String token) =>
      _secureStore.write(StorageKeys.secureToken, token);

  Future<String?> readToken() => _secureStore.read(StorageKeys.secureToken);

  Future<void> clear() async {
    await _keyValueStore.removeWherePrefix(StorageKeys.sessionPrefix);
    await _secureStore.delete(StorageKeys.secureUsername);
    await _secureStore.delete(StorageKeys.securePassword);
    await _secureStore.delete(StorageKeys.secureToken);
  }
}
