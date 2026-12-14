import 'package:dio/dio.dart';

import '../../../../core/error/error_mapper.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/network/api_envelope.dart';
import '../../../../core/network/endpoints/approval_endpoints.dart';
import '../../../../core/network/endpoints/attendance_endpoints.dart';
import '../models/approval_dto.dart';

/// Approval endpoints served by the middleware.
class ApprovalRemoteDataSource {
  ApprovalRemoteDataSource({required Dio dio}) : _dio = dio;

  final Dio _dio;

  Future<List<PendingOvertimeApprovalDto>> pendingOvertime() async {
    final envelope = await _get(ApprovalEndpoints.pendingOvertime);
    return envelope.dataRows
        .map(PendingOvertimeApprovalDto.fromJson)
        .toList(growable: false);
  }

  Future<List<PendingAttendanceApprovalDto>> pendingAttendance() async {
    final envelope = await _get(ApprovalEndpoints.pendingAttendance);
    return envelope.dataRows
        .map(PendingAttendanceApprovalDto.fromJson)
        .toList(growable: false);
  }

  Future<AttendanceRequestDto> attendanceDetail(String id) async {
    final envelope = await _get(AttendanceEndpoints.detail(id));
    final data = envelope.dataItem;
    if (data == null) throw const NotFoundFailure(AppStrings.unknown);
    return AttendanceRequestDto.fromJson(data);
  }

  Future<List<ApprovalStepDto>> attendanceApprovalHistory(String id) async {
    final envelope = await _get(AttendanceEndpoints.approvalHistory(id));
    return envelope.dataRows
        .map(ApprovalStepDto.fromJson)
        .toList(growable: false);
  }

  Future<List<ApprovalHistoryDto>> history() async {
    final envelope = await _get(ApprovalEndpoints.history);
    return envelope.dataRows
        .map(ApprovalHistoryDto.fromJson)
        .toList(growable: false);
  }

  Future<ApprovalDecisionResultDto> decide({
    required String historyId,
    required bool approve,
    String? notes,
  }) async {
    final path = approve
        ? ApprovalEndpoints.approve(historyId)
        : ApprovalEndpoints.reject(historyId);
    final trimmed = notes?.trim();
    final envelope = await _post(
      path,
      data: trimmed == null || trimmed.isEmpty ? null : {'notes': trimmed},
    );
    final data = envelope.dataMap;
    if (data == null) throw const ServerFailure(AppStrings.unknown);
    return ApprovalDecisionResultDto.fromJson(
      data,
      envelopeMessage: envelope.message ?? '',
    );
  }

  Future<ApiEnvelope> _get(String path) async {
    try {
      final response = await _dio.get<Object?>(path);
      return _unwrap(response.data);
    } on DioException catch (error) {
      throw _mapError(error);
    }
  }

  Future<ApiEnvelope> _post(String path, {Object? data}) async {
    try {
      final response = await _dio.post<Object?>(path, data: data);
      return _unwrap(response.data);
    } on DioException catch (error) {
      throw _mapError(error);
    }
  }

  ApiEnvelope _unwrap(Object? body) {
    final envelope = ApiEnvelope.fromBody(body);
    if (envelope == null) throw const ServerFailure(AppStrings.unknown);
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
