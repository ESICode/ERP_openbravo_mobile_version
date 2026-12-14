import '../entities/auth_session.dart';

/// Contract the rest of the app depends on.
///
/// Implementations live in `data/`; nothing above this file knows whether the
/// session comes from Basic auth, a cookie or a mock.
abstract interface class AuthRepository {
  /// Reads a previously stored session without touching the network.
  Future<AuthSession?> restore();

  Future<AuthSession> login({
    required String username,
    required String password,
  });

  /// Re-reads the identity from the server; used to validate a restored session.
  Future<AuthSession> currentUser();

  /// Signs out on this device. When [notifyServer] is true the middleware is
  /// asked to revoke the JWT first (best effort, so an offline device can still
  /// sign out).
  Future<void> logout({bool notifyServer = true});
}
