import 'package:dio/dio.dart';

import '../credential_store.dart';

/// Marks a request that must not trigger the global "session expired" flow,
/// e.g. the credential check performed during login.
const String skipAuthKey = 'skipAuth';

/// Marks a request whose `401` must not fire the global "session expired"
/// flow, even though it still carries the auth header. Used by the best-effort
/// server logout, where the token may already be invalid.
const String skipSessionExpiredKey = 'skipSessionExpired';

/// Adds the Authorization header used by the outgoing request.
///
/// The middleware API expects the JWT from `POST /api/auth/login`; the ERP
/// endpoints keep accepting the HTTP Basic credentials, so the token wins when
/// both are present.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._credentials);

  final CredentialStore _credentials;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra[skipAuthKey] != true) {
      // The keystore read starts during bootstrap but finishes after the first
      // frame. Waiting here is what stops the first request from going out
      // without a header and triggering a spurious sign-out.
      await _credentials.ready;
      final header = _credentials.bearerHeader ?? _credentials.basicHeader;
      if (header != null && !options.headers.containsKey('Authorization')) {
        options.headers['Authorization'] = header;
      }
    }
    handler.next(options);
  }
}
