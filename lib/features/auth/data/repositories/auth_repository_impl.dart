import '../../../../core/config/env.dart';
import '../../../../core/error/errors.dart';
import '../../../../core/network/credential_store.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_datasource.dart';
import '../datasources/auth_remote_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required AuthRemoteDataSource remote,
    required AuthLocalDataSource local,
    required CredentialStore credentials,
  }) : _remote = remote,
       _local = local,
       _credentials = credentials;

  final AuthRemoteDataSource _remote;
  final AuthLocalDataSource _local;
  final CredentialStore _credentials;

  @override
  Future<AuthSession?> restore() => _local.readSession();

  @override
  Future<AuthSession> login({
    required String username,
    required String password,
  }) async {
    if (Env.useFormLogin) {
      // Session mode: the server sets JSESSIONID, the persisted jar keeps it.
      await _remote.formLogin(username: username, password: password);
      final session = await _remote.currentUser(username: username);
      await _local.saveSession(session);
      return session;
    }

    final session = await _remote.validate(
      username: username,
      password: password,
    );

    // Basic mode: every later request must be able to rebuild the header.
    _credentials.set(username: username, password: password);
    await _local.saveCredentials(username: username, password: password);
    await _local.saveSession(session);
    return session;
  }

  @override
  Future<AuthSession> currentUser() async {
    final stored = await _local.readSession();
    if (stored == null) throw const UnauthorizedFailure();

    // Prefer the username saved with the session. The Keystore copy is read in
    // the background after the first frame, so it may still be empty here.
    final session = await _remote.currentUser(
      username: stored.username,
      userId: stored.userId,
    );
    await _local.saveSession(session);
    return session;
  }

  @override
  Future<void> logout() async {
    _credentials.clear();
    await _local.clear();
  }
}
