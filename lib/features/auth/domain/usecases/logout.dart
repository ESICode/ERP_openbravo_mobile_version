import '../repositories/auth_repository.dart';

/// Clears the session from this device.
class Logout {
  const Logout(this._repository);

  final AuthRepository _repository;

  Future<void> call() => _repository.logout();
}
