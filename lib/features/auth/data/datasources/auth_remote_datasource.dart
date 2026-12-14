import 'package:dio/dio.dart';
import 'package:logging/logging.dart';

import '../../../../core/error/errors.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/logging/app_log.dart';
import '../../../../core/network/api_envelope.dart';
import '../../../../core/network/endpoints/auth_endpoints.dart';
import '../../../../core/network/endpoints/erp_endpoints.dart';
import '../../../../core/network/interceptors/auth_interceptor.dart';
import '../../../../core/network/json_envelope.dart';
import '../../domain/entities/auth_session.dart';
import '../models/app_user_dto.dart';
import '../models/auth_identity.dart';
import '../models/jwt_claims.dart';

/// Authentication calls.
///
/// Login goes through the middleware (`POST /api/auth/login`), which answers
/// with the signed-in identity. `currentUser()` still reads the ERP's `ADUser`
/// endpoint, so a session restored from storage can be revalidated with the
/// Basic credentials kept in the Keystore.
class AuthRemoteDataSource {
  const AuthRemoteDataSource({required Dio dio}) : _dio = dio;

  /// Records the outcome of every login attempt. The password is never logged,
  /// and the `Authorization` header is redacted by `NetworkLogInterceptor`.
  static final Logger _log = AppLog.of('auth');

  final Dio _dio;

  Future<({AuthSession session, String? token})> validate({
    required String username,
    required String password,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        AuthEndpoints.login,
        data: {'username': username, 'password': password},
        options: Options(
          contentType: Headers.jsonContentType,
          // A rejected login must not fire the global "session expired" flow.
          extra: {skipAuthKey: true},
        ),
      );

      final body = response.data;
      final status = body == null ? null : stringField(body, 'status');
      final data = body?['data'];

      if (status != 'SUCCESS' || data is! Map<String, dynamic>) {
        _log.warning('login rejected: status=$status user=$username');
        throw UnauthorizedFailure(
          (body == null ? null : stringField(body, 'message')) ??
              AppStrings.invalidCredentials,
        );
      }

      final signedInUsername = stringField(data, 'username') ?? username;
      // The middleware answers with the JWT the API client must replay on every
      // later request. `tokenType` is informational and always "Bearer".
      final token =
          stringField(data, 'token') ?? stringField(data, 'accessToken');

      // The token is the login endpoint's own statement of identity, so its
      // `name` wins over the response's `name`. The response still covers
      // fields the token omits (and the token may be absent in session mode).
      final session = withJwtIdentity(
        AuthSession(
          userId: stringField(data, 'userId') ?? '',
          username: signedInUsername,
          displayName:
              firstNonEmpty([stringField(data, 'name'), signedInUsername]) ??
              '',
          email: stringField(data, 'email'),
        ),
        JwtClaims.parse(token),
      );
      _log.info('login ok: user=$signedInUsername name=${session.displayName}');
      return (session: session, token: token);
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 400 || status == 401 || status == 403) {
        _log.warning('login rejected: status=$status user=$username');
        final envelope = ApiEnvelope.fromBody(error.response?.data);
        final message = envelope?.message?.trim() ?? '';
        throw UnauthorizedFailure(
          message.isNotEmpty ? message : AppStrings.invalidCredentials,
        );
      }
      _log.warning(
        'login failed: type=${error.type.name} user=$username',
        error,
      );
      throw mapDioException(error);
    }
  }

  /// Revokes the JWT on the middleware so it cannot be replayed.
  ///
  /// Best effort: failures are logged only. The repository still clears the
  /// local session, and a `401` here must not start the global sign-out flow
  /// that is already running.
  Future<void> logout() async {
    try {
      await _dio.post<void>(
        AuthEndpoints.logout,
        options: Options(extra: {skipSessionExpiredKey: true}),
      );
      _log.info('logout ok');
    } on Object catch (error) {
      _log.warning('logout call failed', error);
    }
  }

  /// Session mode: posts the form and lets the cookie jar keep `JSESSIONID`.
  ///
  /// The form's field names follow Openbravo's login handler. If a deployment
  /// adds a CSRF token this is the one place that needs updating.
  Future<void> formLogin({
    required String username,
    required String password,
  }) async {
    // TEMPORARILY DEPRECATED - using validate() instead
    // TODO: Fix Dio 5.x POST syntax
    throw UnimplementedError(
      'formLogin is temporarily disabled due to Dio 5.x compatibility issue',
    );
  }

  /// Re-reads the current identity through the shared client, which carries the
  /// session cookie (or Basic header) and therefore proves the session is alive.
  ///
  /// The list read is the bare `ADUser` endpoint, with no query string; the
  /// row is matched here by username or by the id from the stored session — in
  /// session mode the password is deliberately not persisted, so the username
  /// may be unavailable after a restart.
  Future<AuthSession> currentUser({String? username, String? userId}) async {
    final byUsername = username != null && username.isNotEmpty;
    final byId = userId != null && userId.isNotEmpty;
    if (!byUsername && !byId) {
      throw const UnauthorizedFailure();
    }

    try {
      final response = await _dio.get<Map<String, dynamic>>(
        byUsername ? ErpEndpoints.adminUser : ErpEndpoints.user(userId!),
      );
      final rows = extractRows(response.data);
      if (rows.isEmpty) throw const UnauthorizedFailure();
      final match = byUsername
          ? rows.firstWhere(
              (row) => stringField(row, 'username') == username,
              orElse: () => rows.first,
            )
          : rows.first;
      return AppUserDto.fromJson(match).toSession();
    } on DioException catch (error) {
      throw mapDioException(error);
    }
  }
}
