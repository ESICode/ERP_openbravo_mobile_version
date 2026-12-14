import 'dart:async';

import 'package:dio/dio.dart';

import '../unauthorized_handler.dart';
import 'auth_interceptor.dart';

/// Reports expired sessions exactly once per failed request.
///
/// It deliberately does **not** retry. A refresh loop against an ERP that keeps
/// answering `401` is worse than showing the login screen.
class ErrorInterceptor extends Interceptor {
  ErrorInterceptor(this._onUnauthorized);

  final UnauthorizedHandler _onUnauthorized;

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final status = err.response?.statusCode;
    final isLoginRequest = err.requestOptions.extra[skipAuthKey] == true;
    final skipExpired = err.requestOptions.extra[skipSessionExpiredKey] == true;
    if (status == 401 && !isLoginRequest && !skipExpired) {
      unawaited(_onUnauthorized());
    }
    handler.next(err);
  }
}
