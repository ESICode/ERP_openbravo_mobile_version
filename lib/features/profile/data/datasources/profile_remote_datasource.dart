import 'package:dio/dio.dart';
import 'package:logging/logging.dart';

import '../../../../core/error/error_mapper.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/logging/app_log.dart';
import '../../../../core/network/api_envelope.dart';
import '../../../../core/network/endpoints/profile_endpoints.dart';
import '../models/employee_profile_dto.dart';

/// Employee-profile endpoint served by the middleware.
///
/// The Bearer token is attached by the shared auth interceptor on the profile
/// client, so nothing is added here.
class ProfileRemoteDataSource {
  ProfileRemoteDataSource({required Dio dio}) : _dio = dio;

  final Dio _dio;
  final Logger _log = AppLog.of('profile-api');

  /// `GET /api/profile/me` for the signed-in account.
  Future<EmployeeProfileDto> me() async {
    try {
      final response = await _dio.get<Object?>(ProfileEndpoints.me);
      final envelope = _unwrap(response.data);
      final data = envelope.dataItem;
      if (data == null) {
        throw const ServerFailure(AppStrings.unknown);
      }
      return EmployeeProfileDto.fromJson(data);
    } on DioException catch (error) {
      throw _mapError(error);
    }
  }

  ApiEnvelope _unwrap(Object? body) {
    final envelope = ApiEnvelope.fromBody(body);
    if (envelope == null) {
      _log.warning('unexpected response shape: $body');
      throw const ServerFailure(AppStrings.unknown);
    }
    if (!envelope.isSuccess) {
      throw ServerFailure(envelope.message ?? AppStrings.unknown);
    }
    return envelope;
  }

  Failure _mapError(DioException error) {
    final status = error.response?.statusCode;
    if (status == 401 || status == 403) {
      return const UnauthorizedFailure();
    }
    final envelope = ApiEnvelope.fromBody(error.response?.data);
    final message = envelope?.message;
    if (message != null && message.isNotEmpty) {
      return ServerFailure(message, statusCode: status, cause: error);
    }
    return mapDioException(error);
  }
}
