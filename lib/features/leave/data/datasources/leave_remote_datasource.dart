import 'package:dio/dio.dart';
import 'package:logging/logging.dart';

import '../../../../core/error/error_mapper.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/logging/app_log.dart';
import '../../../../core/network/api_envelope.dart';
import '../../../../core/network/endpoints/approval_endpoints.dart';
import '../../../../core/network/endpoints/file_endpoints.dart';
import '../../../../core/network/endpoints/leave_endpoints.dart';
import '../../domain/entities/leave_create_result.dart';
import '../../domain/entities/leave_request.dart';
import '../models/leave_dto.dart';

/// Leave endpoints served by the middleware.
///
/// Every call needs the Bearer token; it is attached by the shared
/// [AuthInterceptor] on the leave client, so nothing is added here.
class LeaveRemoteDataSource {
  LeaveRemoteDataSource({required Dio dio}) : _dio = dio;

  final Dio _dio;
  final Logger _log = AppLog.of('leave-api');

  static const Map<int, String> _monthNumbers = {
    1: '01',
    2: '02',
    3: '03',
    4: '04',
    5: '05',
    6: '06',
    7: '07',
    8: '08',
    9: '09',
    10: '10',
    11: '11',
    12: '12',
  };

  Future<List<LeaveDto>> myRequests({
    DateTime? month,
    LeaveStatusFilterCode? status,
  }) async {
    final envelope = await _get(
      LeaveEndpoints.mine,
      query: {
        if (month != null) 'month': _monthNumbers[month.month],
        if (month != null) 'year': '${month.year}',
        if (status != null) 'status': status.code,
      },
    );
    return envelope.dataRows.map(LeaveDto.fromJson).toList(growable: false);
  }

  Future<LeaveDto> detail(String id) async {
    final envelope = await _get(LeaveEndpoints.detail(id));
    final row = envelope.dataItem;
    if (row == null) {
      throw const NotFoundFailure(AppStrings.leaveNotFound);
    }
    return LeaveDto.fromJson(row);
  }

  Future<List<LeaveDelegateDto>> delegates() async {
    final envelope = await _get(LeaveEndpoints.delegates);
    return envelope.dataRows
        .map(LeaveDelegateDto.fromJson)
        .toList(growable: false);
  }

  /// Uploads the picked files and returns the names the submit body expects.
  ///
  /// The middleware declares a separate endpoint per file count: `upload` for
  /// exactly one file (`file` key) and `upload-multiple` for two or more
  /// (`files` keys).
  Future<UploadedFilesDto> uploadAttachments(
    List<LeaveAttachment> attachments,
  ) async {
    if (attachments.isEmpty) {
      throw const ServerFailure(AppStrings.leaveAttachmentPickFailed);
    }

    final single = attachments.length == 1;
    final form = FormData();
    for (final attachment in attachments) {
      final bytes = attachment.bytes;
      if (bytes == null || bytes.isEmpty) {
        throw const ServerFailure(AppStrings.leaveAttachmentPickFailed);
      }
      form.files.add(
        MapEntry(
          single ? 'file' : 'files',
          MultipartFile.fromBytes(
            bytes,
            filename: attachment.name,
            contentType: DioMediaType.parse(attachment.mimeType),
          ),
        ),
      );
    }

    final envelope = await _post(
      single ? FileEndpoints.upload : FileEndpoints.uploadMultiple,
      data: form,
    );
    final data = envelope.dataMap;
    if (data == null) {
      throw const ServerFailure(AppStrings.unknown);
    }
    return UploadedFilesDto.fromJson(data);
  }

  /// Creates a leave request. `totalDays` is never sent: the server derives it
  /// from the dates. `title` carries the leave type chosen in the form.
  Future<LeaveCreateResult> create({
    required DateTime startDate,
    required DateTime endDate,
    String? title,
    String? reason,
    String? delegateUserId,
    List<String> attachmentNames = const [],
  }) async {
    final trimmedTitle = title?.trim() ?? '';
    final trimmedReason = reason?.trim() ?? '';
    final trimmedDelegate = delegateUserId?.trim() ?? '';
    final envelope = await _post(
      LeaveEndpoints.create,
      data: {
        'startDate': formatApiDateTime(startDate),
        'endDate': formatApiDateTime(endDate),
        if (trimmedTitle.isNotEmpty) 'title': trimmedTitle,
        if (trimmedReason.isNotEmpty) 'reason': trimmedReason,
        if (trimmedDelegate.isNotEmpty) 'delegateUserId': trimmedDelegate,
        if (attachmentNames.isNotEmpty)
          'attachments': attachmentNames.join(','),
      },
    );
    final data = envelope.dataMap;
    if (data == null) {
      throw const ServerFailure(AppStrings.unknown);
    }
    return LeaveCreateResult(
      request: LeaveDto.fromJson(data).toEntity(),
      message: envelope.message?.trim() ?? '',
    );
  }

  Future<List<LeaveApprovalDto>> approvalHistory(String id) async {
    final envelope = await _get(LeaveEndpoints.approvalHistory(id));
    return envelope.dataRows
        .map(LeaveApprovalDto.fromJson)
        .toList(growable: false);
  }

  Future<List<PendingLeaveApprovalDto>> pendingApprovals() async {
    final envelope = await _get(ApprovalEndpoints.pendingLeave);
    return envelope.dataRows
        .map(PendingLeaveApprovalDto.fromJson)
        .toList(growable: false);
  }

  Future<ApprovalResultDto> decide({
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
    if (data == null) {
      throw const ServerFailure(AppStrings.unknown);
    }
    return ApprovalResultDto.fromJson(
      data,
      envelopeMessage: envelope.message ?? '',
    );
  }

  Future<List<LeaveApprovalDto>> decidedHistory() async {
    final envelope = await _get(ApprovalEndpoints.history);
    return envelope.dataRows
        .map(LeaveApprovalDto.fromJson)
        .toList(growable: false);
  }

  Future<ApiEnvelope> _get(String path, {Map<String, dynamic>? query}) async {
    try {
      final response = await _dio.get<Object?>(path, queryParameters: query);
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

/// The three status codes the API filters by.
enum LeaveStatusFilterCode {
  waiting('WA'),
  approved('AP'),
  rejected('RJ');

  const LeaveStatusFilterCode(this.code);

  final String code;
}
