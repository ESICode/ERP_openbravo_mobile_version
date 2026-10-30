import 'package:dio/dio.dart';

import '../../../../core/error/errors.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/credential_store.dart';
import '../../../../core/network/interceptors/auth_interceptor.dart';
import '../../../../core/network/json_envelope.dart';
import '../../domain/entities/auth_session.dart';
import '../models/app_user_dto.dart';

/// Talks to `ADUser` for authentication.
///
/// The REST endpoint answers unauthenticated requests with
/// `401 + WWW-Authenticate: Basic`, so credentials are validated by making one
/// authenticated `GET` and reading the row back.
class AuthRemoteDataSource {
  const AuthRemoteDataSource({required Dio dio}) : _dio = dio;

  final Dio _dio;

  Future<AuthSession> validate({
    required String username,
    required String password,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.users,
        queryParameters: {
          '_where': "username='${_sanitize(username)}'",
          '_startRow': 0,
          '_endRow': 1,
        },
        options: Options(
          headers: {
            'Authorization': CredentialStore.basicHeaderFor(username, password),
          },
          extra: {skipAuthKey: true},
        ),
      );

      final rows = extractRows(response.data);
      if (rows.isEmpty) {
        throw const UnauthorizedFailure(AppStrings.invalidCredentials);
      }
      return AppUserDto.fromJson(rows.first).toSession();
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 401 || status == 403) {
        throw const UnauthorizedFailure(AppStrings.invalidCredentials);
      }
      throw mapDioException(error);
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
  /// Looks up by username when it is known, otherwise by the id from the stored
  /// session — in session mode the password is deliberately not persisted, so
  /// the username may be unavailable after a restart.
  Future<AuthSession> currentUser({String? username, String? userId}) async {
    final byUsername = username != null && username.isNotEmpty;
    final byId = userId != null && userId.isNotEmpty;
    if (!byUsername && !byId) {
      throw const UnauthorizedFailure();
    }

    try {
      final response = await _dio.get<Map<String, dynamic>>(
        byUsername ? ApiEndpoints.users : ApiEndpoints.user(userId!),
        queryParameters: {
          if (byUsername) '_where': "username='${_sanitize(username)}'",
          if (byUsername) '_startRow': 0,
          if (byUsername) '_endRow': 1,
        },
      );
      final rows = extractRows(response.data);
      if (rows.isEmpty) throw const UnauthorizedFailure();
      return AppUserDto.fromJson(rows.first).toSession();
    } on DioException catch (error) {
      throw mapDioException(error);
    }
  }

  static String _sanitize(String value) =>
      value.replaceAll(RegExp(r"['\\]"), '').trim();
}
