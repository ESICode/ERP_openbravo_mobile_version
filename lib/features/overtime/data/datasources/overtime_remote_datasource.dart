import 'package:dio/dio.dart';
import 'package:logging/logging.dart';

import '../../../../core/error/error_mapper.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/logging/app_log.dart';
import '../../../../core/network/api_date.dart';
import '../../../../core/network/api_envelope.dart';
import '../../../../core/network/endpoints/file_endpoints.dart';
import '../../../../core/network/endpoints/overtime_endpoints.dart';
import '../../domain/entities/overtime_create_result.dart';
import '../../domain/entities/overtime_request.dart';
import '../models/overtime_dto.dart';

/// Overtime endpoints served by the middleware.
///
/// Every call needs the Bearer token; it is attached by the shared
/// [AuthInterceptor] on the overtime client, so nothing is added here.
class OvertimeRemoteDataSource {
  OvertimeRemoteDataSource({required Dio dio}) : _dio = dio;

  final Dio _dio;
  final Logger _log = AppLog.of('overtime-api');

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

  Future<List<OvertimeDto>> myRequests({
    DateTime? month,
    OvertimeStatusFilterCode? status,
  }) async {
    final envelope = await _get(
      OvertimeEndpoints.mine,
      query: {
        if (month != null) 'month': _monthNumbers[month.month],
        if (month != null) 'year': '${month.year}',
        if (status != null) 'status': status.code,
      },
    );
    return envelope.dataRows.map(OvertimeDto.fromJson).toList(growable: false);
  }

  Future<OvertimeDto> detail(String id) async {
    final envelope = await _get(OvertimeEndpoints.detail(id));
    final row = envelope.dataItem;
    if (row == null) {
      throw const NotFoundFailure(AppStrings.overtimeNotFound);
    }
    return OvertimeDto.fromJson(row);
  }

  Future<List<OvertimeApprovalDto>> approvalHistory(String id) async {
    final envelope = await _get(OvertimeEndpoints.approvalHistory(id));
    return envelope.dataRows
        .map(OvertimeApprovalDto.fromJson)
        .toList(growable: false);
  }

  /// Uploads the picked files and returns the names the submit body expects.
  ///
  /// The middleware declares a separate endpoint per file count: `upload` for
  /// exactly one file (`file` key) and `upload-multiple` for two or more
  /// (`files` keys).
  Future<List<String>> uploadAttachments(
    List<OvertimeAttachment> attachments,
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
    return _uploadedNames(data);
  }

  /// Creates an overtime request.
  ///
  /// The chosen [type] decides which schedule side receives the total minutes
  /// (work plus break) and the break minutes. The server derives `duration`.
  Future<OvertimeCreateResult> create({
    required DateTime date,
    required String title,
    required int afterDurationMinutes,
    required int afterBreakMinutes,
    required int beforeDurationMinutes,
    required int beforeBreakMinutes,
    String? reason,
    List<String> attachmentNames = const [],
  }) async {
    final trimmedTitle = title.trim();
    final trimmedReason = reason?.trim() ?? '';
    final afterTotalMinutes = afterDurationMinutes + afterBreakMinutes;
    final beforeTotalMinutes = beforeDurationMinutes + beforeBreakMinutes;
    final envelope = await _post(
      OvertimeEndpoints.create,
      data: {
        'overtimeDate': formatApiDateTime(date),
        'title': trimmedTitle,
        if (beforeDurationMinutes > 0) ...{
          'beforeScheduleIn': beforeTotalMinutes,
          'beforeScheduleBreak': beforeBreakMinutes,
        },
        if (afterDurationMinutes > 0) ...{
          'afterScheduleOut': afterTotalMinutes,
          'afterScheduleOutBreak': afterBreakMinutes,
        },
        if (trimmedReason.isNotEmpty) 'reason': trimmedReason,
        if (attachmentNames.isNotEmpty)
          'attachments': attachmentNames.join(','),
      },
    );
    final data = envelope.dataMap;
    if (data == null) {
      throw const ServerFailure(AppStrings.unknown);
    }
    return OvertimeCreateResult(
      request: OvertimeDto.fromJson(data).toEntity(),
      message: envelope.message?.trim() ?? '',
    );
  }

  /// `attachments` (comma separated), `fileNames` and `files[].fileName` have
  /// all appeared across middleware versions.
  List<String> _uploadedNames(Map<String, dynamic> data) {
    final single = data['fileName'];
    if (single is String && single.trim().isNotEmpty) {
      return [single.trim()];
    }

    final fileNames = _strings(data['fileNames']);
    if (fileNames.isNotEmpty) return fileNames;

    final raw = data['attachments'];
    if (raw is String && raw.trim().isNotEmpty) {
      return raw
          .split(',')
          .map((name) => name.trim())
          .where((name) => name.isNotEmpty)
          .toList(growable: false);
    }

    final files = data['files'];
    if (files is List) {
      return files
          .whereType<Map>()
          .map((row) => row['fileName'])
          .whereType<String>()
          .where((name) => name.isNotEmpty)
          .toList(growable: false);
    }
    return const [];
  }

  static List<String> _strings(Object? value) {
    if (value is List) {
      return value
          .whereType<String>()
          .where((item) => item.isNotEmpty)
          .toList(growable: false);
    }
    return const [];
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
enum OvertimeStatusFilterCode {
  waiting('WA'),
  approved('AP'),
  rejected('RJ');

  const OvertimeStatusFilterCode(this.code);

  final String code;
}
