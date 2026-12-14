import '../repositories/auth_repository.dart';

/// Clears the session from this device.
class Logout {
  const Logout(this._repository);

  final AuthRepository _repository;

  /// [notifyServer] also revokes the JWT on the middleware; an expired session
  /// passes `false` because the token is already invalid.
  Future<void> call({bool notifyServer = true}) =>
      _repository.logout(notifyServer: notifyServer);
}
