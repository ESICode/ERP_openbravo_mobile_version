import 'package:dio/dio.dart';
import 'package:logging/logging.dart';

import '../../../../core/error/error_mapper.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/logging/app_log.dart';
import '../../../../core/network/api_envelope.dart';
import '../../../../core/network/endpoints/announcement_endpoints.dart';
import '../models/announcement_dto.dart';

/// Announcement endpoints served by the middleware.
class AnnouncementRemoteDataSource {
  AnnouncementRemoteDataSource({required Dio dio}) : _dio = dio;

  final Dio _dio;
  final Logger _log = AppLog.of('announcement-api');

  Future<List<AnnouncementDto>> announcements() async {
    final envelope = await _get(AnnouncementEndpoints.list);
    return envelope.dataRows
        .map(AnnouncementDto.fromJson)
        .toList(growable: false);
  }

  Future<AnnouncementDto> detail(String id) async {
    final envelope = await _get(AnnouncementEndpoints.detail(id));
    final row = envelope.dataItem;
    if (row == null) {
      throw const NotFoundFailure(AppStrings.announcementNotFound);
    }
    return AnnouncementDto.fromJson(row);
  }

  Future<ApiEnvelope> _get(String path) async {
    try {
      final response = await _dio.get<Object?>(path);
      return _unwrap(response.data);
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
