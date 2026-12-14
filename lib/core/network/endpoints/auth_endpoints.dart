import '../../config/api_facade.dart';

/// Authentication endpoints on the middleware, rooted at the API host.
abstract final class AuthEndpoints {
  /// `POST /api/auth/login` with `{username, password}` returns the signed-in
  /// identity and a Bearer token.
  static String get login => ApiFacade.api('/api/auth/login');

  /// `POST /api/auth/logout` revokes the current token.
  static String get logout => ApiFacade.api('/api/auth/logout');
}
