import 'package:dio/dio.dart';
import 'package:logging/logging.dart';

import '../../../../core/error/error_mapper.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/logging/app_log.dart';
import '../../../../core/network/api_date.dart';
import '../../../../core/network/api_envelope.dart';
import '../../../../core/network/endpoints/attendance_endpoints.dart';
import '../../../../core/network/endpoints/file_endpoints.dart';
import '../../domain/entities/attendance_clock.dart';
import '../../domain/entities/attendance_record.dart';
import '../models/attendance_dto.dart';

/// Manual-attendance endpoints served by the middleware.
class AttendanceRemoteDataSource {
  AttendanceRemoteDataSource({required Dio dio}) : _dio = dio;

  final Dio _dio;
  final Logger _log = AppLog.of('attendance-api');

  /// Today's clock-in/out record for the dashboard.
  ///
  /// A missing record is not an error: the endpoint may answer with an empty
  /// `data` object or a 404 before the employee clocks in.
  Future<AttendanceTodayDto?> today() async {
    try {
      final envelope = await _get(AttendanceEndpoints.today);
      final data = envelope.dataItem;
      if (data == null || data.isEmpty) return null;
      return AttendanceTodayDto.fromJson(data);
    } on ServerFailure catch (error) {
      if (error.statusCode == 404) return null;
      rethrow;
    } on NotFoundFailure {
      return null;
    }
  }

  Future<List<AttendanceDto>> myRequests({
    DateTime? month,
    AttendanceStatus? status,
  }) async {
    final envelope = await _get(
      AttendanceEndpoints.mine,
      query: {
        if (month != null) 'month': month.month.toString().padLeft(2, '0'),
        if (month != null) 'year': '${month.year}',
        if (status != null) 'status': _statusCode(status),
      },
    );
    return envelope.dataRows
        .map(AttendanceDto.fromJson)
        .toList(growable: false);
  }

  /// Uploads the picked photos and returns the names the submit body expects.
  ///
  /// The middleware declares a separate endpoint per file count: `upload` for
  /// exactly one file (`file` key) and `upload-multiple` for two or more
  /// (`files` keys).
  Future<List<String>> uploadAttachments(
    List<AttendanceAttachment> attachments,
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

  Future<AttendanceCreateResult> create({
    DateTime? jamMasuk,
    DateTime? jamKeluar,
    required String reason,
    String catatanMasuk = '',
    String catatanKeluar = '',
    List<String> attachmentNames = const [],
  }) async {
    final masuk = catatanMasuk.trim();
    final keluar = catatanKeluar.trim();
    final envelope = await _post(
      AttendanceEndpoints.create,
      data: {
        'reason': reason.trim(),
        if (jamMasuk != null) 'jamMasuk': formatApiTimestamp(jamMasuk),
        if (masuk.isNotEmpty) 'catatanMasuk': masuk,
        if (jamKeluar != null) 'jamKeluar': formatApiTimestamp(jamKeluar),
        if (keluar.isNotEmpty) 'catatanKeluar': keluar,
        if (attachmentNames.isNotEmpty) ...{
          'attachments': attachmentNames.join(','),
          if (attachmentNames.length > 1) 'attachmentList': attachmentNames,
        },
      },
    );
    final row = envelope.dataItem;
    if (row == null) throw const ServerFailure(AppStrings.unknown);
    return AttendanceCreateResult(
      record: AttendanceDto.fromJson(row).toEntity(),
      message: envelope.message?.trim() ?? '',
    );
  }

  Future<List<AttendanceApprovalStepDto>> approvalHistory(String id) async {
    final envelope = await _get(AttendanceEndpoints.approvalHistory(id));
    return envelope.dataRows
        .map(AttendanceApprovalStepDto.fromJson)
        .toList(growable: false);
  }

  /// Records one clock-in/out through `POST /api/attendance/clock`.
  ///
  /// The selfie is uploaded first, so [attachmentName] is the file name returned
  /// by `/api/files/upload`.
  Future<AttendanceClockResult> clock({
    required AttendanceClockType type,
    required String lokasi,
    required DateTime timestamp,
    String catatan = '',
    String attachmentName = '',
  }) async {
    final note = catatan.trim();
    final attachment = attachmentName.trim();
    final envelope = await _post(
      AttendanceEndpoints.clock,
      data: {
        'type': type.apiValue,
        'lokasi': lokasi.trim(),
        if (note.isNotEmpty) 'catatan': note,
        if (attachment.isNotEmpty) 'attachments': attachment,
        'timestamp': formatApiTimestamp(timestamp),
      },
    );
    final data = envelope.dataMap;
    return AttendanceClockResult(
      message: envelope.message?.trim() ?? '',
      type: type,
      clockIn: parseApiLocalDate(data?['jamMasuk'] ?? data?['clockIn']),
      clockOut: parseApiLocalDate(data?['jamKeluar'] ?? data?['clockOut']),
    );
  }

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

  static String _statusCode(AttendanceStatus status) {
    return switch (status) {
      AttendanceStatus.pending => 'WA',
      AttendanceStatus.approved => 'AP',
      AttendanceStatus.rejected => 'RJ',
    };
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
