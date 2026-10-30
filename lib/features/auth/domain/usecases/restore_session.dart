import '../entities/auth_session.dart';
import '../repositories/auth_repository.dart';

/// Loads the persisted session so the app can start logged in.
class RestoreSession {
  const RestoreSession(this._repository);

  final AuthRepository _repository;

  Future<AuthSession?> call() => _repository.restore();
}
