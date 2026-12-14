import '../../../../core/network/api_date.dart';
import '../../../../core/network/endpoints/file_endpoints.dart';
import '../../domain/entities/attendance_record.dart';
import '../../domain/entities/attendance_today.dart';

String? _string(Object? value) {
  if (value is String) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
  return null;
}

int _int(Object? value) {
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value.trim()) ?? 0;
  return 0;
}

List<String> _strings(Object? value) {
  if (value is List) {
    return value
        .whereType<String>()
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }
  return const [];
}

const Map<String, String> _mimeByExtension = {
  'png': 'image/png',
  'jpg': 'image/jpeg',
  'jpeg': 'image/jpeg',
  'webp': 'image/webp',
  'gif': 'image/gif',
  'pdf': 'application/pdf',
};

String _mimeFor(String name) {
  final dot = name.lastIndexOf('.');
  if (dot < 0 || dot == name.length - 1) return 'application/octet-stream';
  return _mimeByExtension[name.substring(dot + 1).toLowerCase()] ??
      'application/octet-stream';
}

String _fileNameFromUrl(String url) {
  final segments = Uri.tryParse(url)?.pathSegments;
  if (segments != null && segments.isNotEmpty) return segments.last;
  return url.trim().split(RegExp(r'[/\\]')).last;
}

/// Reads `attachmentUrls` (also `attachmentURLs`) first, then the comma-joined
/// `attachments` string returned by the middleware.
List<AttendanceAttachment> _attachmentsFrom(Map<String, dynamic> json) {
  final urls = <String>[
    ..._strings(json['attachmentUrls']),
    ..._strings(json['attachmentURLs']),
  ];
  if (urls.isNotEmpty) {
    return urls
        .toSet()
        .map((url) {
          final name = _fileNameFromUrl(url);
          return AttendanceAttachment(
            name: name,
            mimeType: _mimeFor(name),
            url: url.startsWith('http') ? url : FileEndpoints.download(name),
          );
        })
        .toList(growable: false);
  }

  final raw = _string(json['attachments']);
  if (raw == null) return const [];
  return raw
      .split(',')
      .map((name) => name.trim())
      .where((name) => name.isNotEmpty)
      .map(
        (name) => AttendanceAttachment(
          name: _fileNameFromUrl(name),
          mimeType: _mimeFor(name),
          url: FileEndpoints.download(name),
        ),
      )
      .toList(growable: false);
}

/// One row of `/api/attendance/manual/my` and
/// `/api/attendance/manual/{id}`.
class AttendanceDto {
  const AttendanceDto({
    required this.id,
    required this.reason,
    required this.created,
    this.documentNo = '',
    this.ownerId = '',
    this.jamMasuk,
    this.jamKeluar,
    this.catatanMasuk = '',
    this.catatanKeluar = '',
    this.lokasiMasuk = '',
    this.lokasiKeluar = '',
    this.status = AttendanceStatus.pending,
    this.statusLabel = '',
    this.attachments = const [],
  });

  final String id;
  final String documentNo;
  final String ownerId;
  final String reason;
  final String catatanMasuk;
  final String catatanKeluar;
  final String lokasiMasuk;
  final String lokasiKeluar;
  final DateTime? jamMasuk;
  final DateTime? jamKeluar;
  final DateTime created;
  final AttendanceStatus status;
  final String statusLabel;
  final List<AttendanceAttachment> attachments;

  factory AttendanceDto.fromJson(Map<String, dynamic> json) {
    final jamMasuk = parseApiDate(json['jamMasuk']);
    final jamKeluar = parseApiDate(json['jamKeluar']);
    return AttendanceDto(
      id: _string(json['id']) ?? '',
      documentNo: _string(json['value']) ?? '',
      ownerId: _string(json['adUserId']) ?? '',
      reason: _string(json['reason']) ?? '',
      catatanMasuk: _string(json['catatanMasuk']) ?? '',
      catatanKeluar: _string(json['catatanKeluar']) ?? '',
      lokasiMasuk: _string(json['lokasiMasuk']) ?? '',
      lokasiKeluar: _string(json['lokasiKeluar']) ?? '',
      jamMasuk: jamMasuk,
      jamKeluar: jamKeluar,
      created: parseApiDate(json['created']) ?? jamMasuk ?? DateTime.now(),
      status: attendanceStatusFrom(json['status']),
      statusLabel: _string(json['statusLabel']) ?? '',
      attachments: _attachmentsFrom(json),
    );
  }

  AttendanceRecord toEntity() {
    return AttendanceRecord(
      id: id,
      documentNo: documentNo,
      ownerId: ownerId,
      reason: reason,
      catatanMasuk: catatanMasuk,
      catatanKeluar: catatanKeluar,
      lokasiMasuk: lokasiMasuk,
      lokasiKeluar: lokasiKeluar,
      jamMasuk: jamMasuk,
      jamKeluar: jamKeluar,
      created: created,
      status: status,
      statusLabel: statusLabel,
      attachments: attachments,
    );
  }
}

/// The signed-in employee's record from `/api/attendance/today`.
class AttendanceTodayDto {
  const AttendanceTodayDto({required this.id, this.jamMasuk, this.jamKeluar});

  final String id;
  final DateTime? jamMasuk;
  final DateTime? jamKeluar;

  factory AttendanceTodayDto.fromJson(Map<String, dynamic> json) {
    return AttendanceTodayDto(
      id: _string(json['id']) ?? '',
      jamMasuk: parseApiLocalDate(json['jamMasuk']),
      jamKeluar: parseApiLocalDate(json['jamKeluar']),
    );
  }

  AttendanceToday toEntity() {
    return AttendanceToday(id: id, jamMasuk: jamMasuk, jamKeluar: jamKeluar);
  }
}

/// One row of `/api/attendance/manual/{id}/approval-history`.
class AttendanceApprovalStepDto {
  const AttendanceApprovalStepDto({
    required this.id,
    required this.action,
    required this.stepLevel,
    this.notes,
    this.actionAt,
  });

  final String id;
  final String action;
  final int stepLevel;
  final String? notes;
  final DateTime? actionAt;

  factory AttendanceApprovalStepDto.fromJson(Map<String, dynamic> json) {
    return AttendanceApprovalStepDto(
      id: _string(json['id']) ?? '',
      action: _string(json['action']) ?? '',
      stepLevel: _int(json['stepLevel']),
      notes: _string(json['notes']),
      actionAt: parseApiDate(json['actionAt']),
    );
  }

  AttendanceApprovalStep toEntity() {
    return AttendanceApprovalStep(
      id: id,
      action: action,
      stepLevel: stepLevel,
      notes: notes,
      actionAt: attendanceStatusFrom(action) == AttendanceStatus.pending
          ? null
          : actionAt,
    );
  }
}
