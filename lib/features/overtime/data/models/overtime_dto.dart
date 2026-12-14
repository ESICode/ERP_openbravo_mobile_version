import 'dart:math' as math;

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/network/api_date.dart';
import '../../../../core/network/endpoints/file_endpoints.dart';
import '../../domain/entities/overtime_request.dart';

const Map<String, String> _mimeByExtension = {
  'png': 'image/png',
  'jpg': 'image/jpeg',
  'jpeg': 'image/jpeg',
  'webp': 'image/webp',
  'gif': 'image/gif',
  'pdf': 'application/pdf',
  'doc': 'application/msword',
  'docx':
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
};

String? _string(Object? value) {
  if (value is String) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
  return null;
}

List<String> _strings(Object? value) {
  if (value is List) {
    return value
        .whereType<String>()
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }
  return const [];
}

/// Reads a minute value that may arrive as a number or a numeric string.
///
/// The older middleware shape used a timestamp for the schedule fields, so
/// anything unparsable becomes `0` instead of failing the whole document.
int _minutes(Object? value) {
  if (value is num) return value.round();
  if (value is String) return num.tryParse(value.trim())?.round() ?? 0;
  return 0;
}

String _mimeFor(String name) {
  final dot = name.lastIndexOf('.');
  if (dot < 0 || dot == name.length - 1) return 'application/octet-stream';
  return _mimeByExtension[name.substring(dot + 1).toLowerCase()] ??
      'application/octet-stream';
}

OvertimeAttachment _attachmentFromUrl(String url) {
  final segments = Uri.tryParse(url)?.pathSegments;
  final name = segments != null && segments.isNotEmpty ? segments.last : url;
  return OvertimeAttachment(
    name: name,
    mimeType: _mimeFor(name),
    sizeBytes: 0,
    url: url,
  );
}

/// Server attachments arrive as public URLs plus the comma separated names the
/// submit body uses; the names alone are enough for the UI.
List<OvertimeAttachment> _attachmentsFrom(Map<String, dynamic> json) {
  final urls = _strings(json['attachmentUrls']);
  if (urls.isNotEmpty) {
    return urls.map(_attachmentFromUrl).toList(growable: false);
  }
  final raw = _string(json['attachments']);
  if (raw == null) return const [];
  return raw
      .split(',')
      .map((name) => name.trim())
      .where((name) => name.isNotEmpty)
      .map(
        (name) => OvertimeAttachment(
          name: name,
          mimeType: _mimeFor(name),
          sizeBytes: 0,
          // Names alone are enough to reach the file on the middleware; the
          // URL is already absolute when the facade resolves it.
          url: FileEndpoints.download(name),
        ),
      )
      .toList(growable: false);
}

/// Maps the API status codes to the UI enum.
OvertimeStatus overtimeStatusFrom(Object? value) {
  switch (_string(value)?.toUpperCase()) {
    case 'AP':
    case 'APPROVED':
      return OvertimeStatus.approved;
    case 'RJ':
    case 'REJECTED':
      return OvertimeStatus.rejected;
    case 'CANCELLED':
      return OvertimeStatus.cancelled;
    default:
      return OvertimeStatus.pending;
  }
}

/// One overtime document (`/api/overtime/my`, `/api/overtime/{id}`).
class OvertimeDto {
  const OvertimeDto({
    required this.id,
    required this.title,
    required this.date,
    required this.duration,
    required this.breakDuration,
    required this.afterWorkDuration,
    required this.afterBreakDuration,
    required this.beforeWorkDuration,
    required this.beforeBreakDuration,
    required this.reason,
    required this.status,
    required this.submittedAt,
    required this.attachments,
    this.ownerId = '',
  });

  final String id;
  final String title;
  final DateTime date;
  final Duration duration;
  final Duration breakDuration;
  final Duration afterWorkDuration;
  final Duration afterBreakDuration;
  final Duration beforeWorkDuration;
  final Duration beforeBreakDuration;
  final String reason;
  final OvertimeStatus status;
  final DateTime submittedAt;
  final List<OvertimeAttachment> attachments;
  final String ownerId;

  factory OvertimeDto.fromJson(Map<String, dynamic> json) {
    final date = parseApiDate(json['overtimeDate']) ?? DateTime.now();
    final rawBreakMinutes = _minutes(json['breakDuration']);
    final beforeScheduleIn = _minutes(json['beforeScheduleIn']);
    final beforeScheduleBreak = _minutes(json['beforeScheduleBreak']);
    final afterScheduleOut = _minutes(json['afterScheduleOut']);
    final afterScheduleOutBreak = _minutes(json['afterScheduleOutBreak']);
    final breakMinutes = rawBreakMinutes > 0
        ? rawBreakMinutes
        : beforeScheduleBreak + afterScheduleOutBreak;
    var durationMinutes = _minutes(json['duration']);
    if (durationMinutes == 0) {
      durationMinutes = math.max(
        0,
        beforeScheduleIn + afterScheduleOut - breakMinutes,
      );
    }

    // Each API side stores the work time plus its break; split them again for
    // the detail rows. Documents from the older middleware have no side fields,
    // so their combined duration is treated as the after-schedule side.
    final hasSideFields = afterScheduleOut > 0 || beforeScheduleIn > 0;
    final afterWorkMinutes = hasSideFields
        ? math.max(0, afterScheduleOut - afterScheduleOutBreak)
        : math.max(0, durationMinutes - breakMinutes);
    final afterBreakMinutes = hasSideFields
        ? afterScheduleOutBreak
        : breakMinutes;
    final beforeWorkMinutes = hasSideFields
        ? math.max(0, beforeScheduleIn - beforeScheduleBreak)
        : 0;
    final beforeBreakMinutes = hasSideFields ? beforeScheduleBreak : 0;
    final reason = _string(json['reason']) ?? '';
    final title = _string(json['title']) ?? reason;

    return OvertimeDto(
      id: _string(json['id']) ?? '',
      title: title.isEmpty ? AppStrings.overtimeFallbackTitle : title,
      date: date,
      duration: Duration(minutes: durationMinutes),
      breakDuration: Duration(minutes: breakMinutes),
      afterWorkDuration: Duration(minutes: afterWorkMinutes),
      afterBreakDuration: Duration(minutes: afterBreakMinutes),
      beforeWorkDuration: Duration(minutes: beforeWorkMinutes),
      beforeBreakDuration: Duration(minutes: beforeBreakMinutes),
      reason: reason,
      status: overtimeStatusFrom(json['status']),
      submittedAt: parseApiDate(json['created']) ?? date,
      attachments: _attachmentsFrom(json),
      ownerId: _string(json['adUserId']) ?? '',
    );
  }

  OvertimeRequest toEntity() {
    return OvertimeRequest(
      id: id,
      status: status,
      date: date,
      title: title,
      duration: duration,
      breakDuration: breakDuration,
      afterWorkDuration: afterWorkDuration,
      afterBreakDuration: afterBreakDuration,
      beforeWorkDuration: beforeWorkDuration,
      beforeBreakDuration: beforeBreakDuration,
      reason: reason,
      submittedAt: submittedAt,
      attachments: attachments,
      ownerId: ownerId,
    );
  }
}

/// One step of `/api/overtime/{id}/approval-history`.
class OvertimeApprovalDto {
  const OvertimeApprovalDto({
    required this.id,
    required this.stepLevel,
    required this.action,
    required this.notes,
    required this.actionAt,
  });

  final String id;
  final int stepLevel;
  final String action;
  final String? notes;
  final DateTime? actionAt;

  factory OvertimeApprovalDto.fromJson(Map<String, dynamic> json) {
    return OvertimeApprovalDto(
      id: _string(json['id']) ?? '',
      stepLevel: _minutes(json['stepLevel']),
      action: _string(json['action']) ?? '',
      notes: _string(json['notes']),
      actionAt: parseApiDate(json['actionAt']),
    );
  }

  OvertimeStatus get status => overtimeStatusFrom(action);

  /// The API sends an approver id, not a name. The backend writes the name into
  /// `notes` ("Disetujui oleh …"), so that is the only source for the UI.
  String get approverName {
    final text = notes;
    if (text == null) return AppStrings.leaveApproverFallback;
    for (final prefix in const [
      'Disetujui oleh ',
      'Ditolak oleh ',
      'Menunggu persetujuan ',
    ]) {
      if (text.startsWith(prefix) && text.length > prefix.length) {
        return text.substring(prefix.length).trim();
      }
    }
    return AppStrings.leaveApproverFallback;
  }

  OvertimeApproval toEntity() {
    return OvertimeApproval(
      approverName: approverName,
      status: status,
      // A pending step carries the creation timestamp, not a decision.
      decidedAt: status == OvertimeStatus.pending ? null : actionAt,
      note: notes,
      stepLevel: stepLevel,
      historyId: id,
    );
  }
}
