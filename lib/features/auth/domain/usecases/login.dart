import '../entities/auth_session.dart';
import '../repositories/auth_repository.dart';

/// Validates credentials against the ERP and persists the session.
class Login {
  const Login(this._repository);

  final AuthRepository _repository;

  Future<AuthSession> call({
    required String username,
    required String password,
  }) => _repository.login(username: username, password: password);
}
