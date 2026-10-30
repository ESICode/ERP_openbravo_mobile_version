import 'package:dio/dio.dart';

import '../credential_store.dart';

/// Marks a request that must not trigger the global "session expired" flow,
/// e.g. the credential check performed during login.
const String skipAuthKey = 'skipAuth';

/// Adds HTTP Basic credentials when the app runs in `basic` auth mode.
///
/// In `session` mode the jar replays `JSESSIONID` instead and this interceptor
/// is a no-op.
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
      final header = _credentials.basicHeader;
      if (header != null && !options.headers.containsKey('Authorization')) {
        options.headers['Authorization'] = header;
      }
    }
    handler.next(options);
  }
}
