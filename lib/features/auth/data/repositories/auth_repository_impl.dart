import '../../../../core/config/env.dart';
import '../../../../core/error/errors.dart';
import '../../../../core/network/credential_store.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_datasource.dart';
import '../datasources/auth_remote_datasource.dart';
import '../models/auth_identity.dart';
import '../models/jwt_claims.dart';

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
  Future<AuthSession?> restore() async {
    final stored = await _local.readSession();
    if (stored == null) return null;

    // The keystore read starts during bootstrap and may already be done. When
    // it is, refresh an old session immediately; otherwise `currentUser()`
    // picks it up after the first frame.
    if (_credentials.hasToken) return _refreshFromToken(stored);
    return stored;
  }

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

    final result = await _remote.validate(
      username: username,
      password: password,
    );

    // The token authenticates the middleware API; the Basic header is still
    // what the ERP endpoints expect, so both are kept.
    _credentials.set(username: username, password: password);
    _credentials.setToken(result.token);
    await _local.saveCredentials(username: username, password: password);
    if (result.token != null && result.token!.isNotEmpty) {
      await _local.saveToken(result.token!);
    }
    await _local.saveSession(result.session);
    return result.session;
  }

  @override
  Future<AuthSession> currentUser() async {
    final stored = await _local.readSession();
    if (stored == null) throw const UnauthorizedFailure();

    // With a middleware token the identity can be trusted until the API
    // rejects it; an ERP round-trip would fail whenever that server is
    // unreachable and would sign the user out for no reason.
    await _credentials.ready;
    if (_credentials.hasToken) return _refreshFromToken(stored);

    // The ERP is the only other identity source and needs its own host. A build
    // without `ERP_BASE_URL` (basic mode) cannot ask it, so keep the session
    // rather than failing the start: the token, when present, was already
    // checked above.
    if (Env.baseUrl.isEmpty) return stored;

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
  Future<void> logout({bool notifyServer = true}) async {
    // Revoke the token while the credentials that authenticate the call are
    // still present. The remote call is best effort, so local sign-out always
    // completes even when the device is offline.
    if (notifyServer) {
      try {
        await _remote.logout();
      } on Object {
        // Ignored: clearing the local session is the priority.
      }
    }
    _credentials.clear();
    await _local.clear();
  }

  /// Rebuilds a stored session from the JWT it was signed in with.
  ///
  /// Installations that saved a session before the token's `name` was used
  /// would otherwise keep showing the old/blank display name forever.
  Future<AuthSession> _refreshFromToken(AuthSession stored) async {
    final refreshed = withJwtIdentity(
      stored,
      JwtClaims.parse(_credentials.token),
    );
    if (!_sameIdentity(stored, refreshed)) {
      await _local.saveSession(refreshed);
    }
    return refreshed;
  }

  static bool _sameIdentity(AuthSession a, AuthSession b) =>
      a.userId == b.userId &&
      a.username == b.username &&
      a.displayName == b.displayName &&
      a.email == b.email &&
      a.organization == b.organization;
}
