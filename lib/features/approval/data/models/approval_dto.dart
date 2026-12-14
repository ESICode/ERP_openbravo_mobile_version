import 'dart:math' as math;

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/network/api_date.dart';
import '../../../../core/network/endpoints/file_endpoints.dart';
import '../../../leave/domain/entities/leave_request.dart';
import '../../domain/entities/approval_attachment.dart';
import '../../domain/entities/approval_decision_result.dart';
import '../../domain/entities/approval_history_entry.dart';
import '../../domain/entities/pending_attendance_approval.dart';
import '../../domain/entities/pending_overtime_approval.dart';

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

int _minutes(Object? value) {
  if (value is num) return value.round();
  if (value is String) return num.tryParse(value.trim())?.round() ?? 0;
  return 0;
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

String _mimeFor(String name) {
  final dot = name.lastIndexOf('.');
  if (dot < 0 || dot == name.length - 1) return 'application/octet-stream';
  return _mimeByExtension[name.substring(dot + 1).toLowerCase()] ??
      'application/octet-stream';
}

ApprovalAttachment _attachmentFromUrl(String url) {
  final segments = Uri.tryParse(url)?.pathSegments;
  final name = segments != null && segments.isNotEmpty ? segments.last : url;
  return ApprovalAttachment(name: name, mimeType: _mimeFor(name), url: url);
}

List<ApprovalAttachment> approvalAttachmentsFrom(Map<String, dynamic> json) {
  final urls = <String>[
    ..._strings(json['attachmentUrls']),
    ..._strings(json['attachmentURLs']),
  ];
  if (urls.isNotEmpty) {
    return urls.toSet().map(_attachmentFromUrl).toList(growable: false);
  }
  final raw = _string(json['attachments']);
  if (raw == null) return const [];
  return raw
      .split(',')
      .map((name) => name.trim())
      .where((name) => name.isNotEmpty)
      .map(
        (name) => ApprovalAttachment(
          name: name,
          mimeType: _mimeFor(name),
          url: FileEndpoints.download(name),
        ),
      )
      .toList(growable: false);
}

/// One row of `/api/approval/pending/overtime`.
class PendingOvertimeApprovalDto {
  const PendingOvertimeApprovalDto({
    required this.historyId,
    required this.documentId,
    required this.documentNo,
    required this.requesterName,
    required this.overtimeDate,
    required this.submittedAt,
    required this.reason,
    required this.duration,
    required this.breakDuration,
    required this.afterWorkDuration,
    required this.afterBreakDuration,
    required this.beforeWorkDuration,
    required this.beforeBreakDuration,
    required this.stepLevel,
    required this.attachments,
    this.title = '',
  });

  final String historyId;
  final String documentId;
  final String documentNo;
  final String requesterName;
  final DateTime overtimeDate;
  final DateTime submittedAt;
  final String reason;

  /// `judul lembur`, the card heading. Older middleware omits it.
  final String title;
  final Duration duration;
  final Duration breakDuration;
  final Duration afterWorkDuration;
  final Duration afterBreakDuration;
  final Duration beforeWorkDuration;
  final Duration beforeBreakDuration;
  final int stepLevel;
  final List<ApprovalAttachment> attachments;

  factory PendingOvertimeApprovalDto.fromJson(Map<String, dynamic> json) {
    final date = parseApiDate(json['overtimeDate']) ?? DateTime.now();
    final rawBreak = _minutes(json['breakDuration']);
    final after = _minutes(json['afterScheduleOut']);
    final afterBreak = _minutes(json['afterScheduleOutBreak']);
    final before = _minutes(json['beforeScheduleIn']);
    final beforeBreak = _minutes(json['beforeScheduleBreak']);
    final breakMinutes = rawBreak > 0 ? rawBreak : afterBreak + beforeBreak;
    var duration = _minutes(json['duration']);
    if (duration == 0) {
      duration = math.max(0, after + before - breakMinutes);
    }
    final hasSideFields = after > 0 || before > 0;
    final afterWork = hasSideFields
        ? math.max(0, after - afterBreak)
        : math.max(0, duration - breakMinutes);
    final beforeWork = hasSideFields ? math.max(0, before - beforeBreak) : 0;

    return PendingOvertimeApprovalDto(
      historyId: _string(json['historyId']) ?? '',
      documentId: _string(json['documentId']) ?? '',
      documentNo: _string(json['documentNo']) ?? '',
      requesterName:
          _string(json['requesterName']) ?? AppStrings.leaveRequesterFallback,
      overtimeDate: date,
      submittedAt: parseApiDate(json['submittedAt']) ?? date,
      reason: _string(json['reason']) ?? '',
      title: _string(json['title']) ?? '',
      duration: Duration(minutes: duration),
      breakDuration: Duration(minutes: breakMinutes),
      afterWorkDuration: Duration(minutes: afterWork),
      afterBreakDuration: Duration(minutes: afterBreak),
      beforeWorkDuration: Duration(minutes: beforeWork),
      beforeBreakDuration: Duration(minutes: beforeBreak),
      stepLevel: _int(json['stepLevel']),
      attachments: approvalAttachmentsFrom(json),
    );
  }

  PendingOvertimeApproval toEntity() {
    return PendingOvertimeApproval(
      historyId: historyId,
      documentId: documentId,
      documentNo: documentNo,
      requesterName: requesterName,
      overtimeDate: overtimeDate,
      submittedAt: submittedAt,
      reason: reason,
      title: title,
      duration: duration,
      breakDuration: breakDuration,
      afterWorkDuration: afterWorkDuration,
      afterBreakDuration: afterBreakDuration,
      beforeWorkDuration: beforeWorkDuration,
      beforeBreakDuration: beforeBreakDuration,
      stepLevel: stepLevel,
      attachments: attachments,
    );
  }
}

/// One row of `/api/approval/pending/attendance`.
class PendingAttendanceApprovalDto {
  const PendingAttendanceApprovalDto({
    required this.historyId,
    required this.documentId,
    required this.documentNo,
    required this.requesterName,
    required this.submittedAt,
    required this.reason,
    required this.jamMasuk,
    required this.jamKeluar,
    required this.lokasiMasuk,
    required this.lokasiKeluar,
    required this.catatanMasuk,
    required this.catatanKeluar,
    required this.stepLevel,
    required this.attachments,
  });

  final String historyId;
  final String documentId;
  final String documentNo;
  final String requesterName;
  final DateTime submittedAt;
  final String reason;
  final DateTime? jamMasuk;
  final DateTime? jamKeluar;
  final String lokasiMasuk;
  final String lokasiKeluar;
  final String catatanMasuk;
  final String catatanKeluar;
  final int stepLevel;
  final List<ApprovalAttachment> attachments;

  factory PendingAttendanceApprovalDto.fromJson(Map<String, dynamic> json) {
    final masuk = parseApiDate(json['jamMasuk']);
    return PendingAttendanceApprovalDto(
      historyId: _string(json['historyId']) ?? '',
      documentId: _string(json['documentId']) ?? '',
      documentNo: _string(json['documentNo']) ?? '',
      requesterName:
          _string(json['requesterName']) ?? AppStrings.leaveRequesterFallback,
      submittedAt: parseApiDate(json['submittedAt']) ?? masuk ?? DateTime.now(),
      reason: _string(json['reason']) ?? '',
      jamMasuk: masuk,
      jamKeluar: parseApiDate(json['jamKeluar']),
      lokasiMasuk: _string(json['lokasiMasuk']) ?? '',
      lokasiKeluar: _string(json['lokasiKeluar']) ?? '',
      catatanMasuk: _string(json['catatanMasuk']) ?? '',
      catatanKeluar: _string(json['catatanKeluar']) ?? '',
      stepLevel: _int(json['stepLevel']),
      attachments: approvalAttachmentsFrom(json),
    );
  }

  PendingAttendanceApproval toEntity() {
    return PendingAttendanceApproval(
      historyId: historyId,
      documentId: documentId,
      documentNo: documentNo,
      requesterName: requesterName,
      submittedAt: submittedAt,
      reason: reason,
      jamMasuk: jamMasuk,
      jamKeluar: jamKeluar,
      lokasiMasuk: lokasiMasuk,
      lokasiKeluar: lokasiKeluar,
      catatanMasuk: catatanMasuk,
      catatanKeluar: catatanKeluar,
      stepLevel: stepLevel,
      attachments: attachments,
    );
  }
}

/// Full manual-attendance document (`GET /api/attendance/manual/{id}`).
class AttendanceRequestDto {
  const AttendanceRequestDto({
    required this.id,
    required this.reason,
    required this.jamMasuk,
    required this.jamKeluar,
    required this.lokasiMasuk,
    required this.lokasiKeluar,
    required this.catatanMasuk,
    required this.catatanKeluar,
    required this.submittedAt,
    required this.attachments,
  });

  final String id;
  final String reason;
  final DateTime? jamMasuk;
  final DateTime? jamKeluar;
  final String lokasiMasuk;
  final String lokasiKeluar;
  final String catatanMasuk;
  final String catatanKeluar;
  final DateTime? submittedAt;
  final List<ApprovalAttachment> attachments;

  factory AttendanceRequestDto.fromJson(Map<String, dynamic> json) {
    return AttendanceRequestDto(
      id: _string(json['id']) ?? '',
      reason: _string(json['reason']) ?? '',
      jamMasuk: parseApiDate(json['jamMasuk']),
      jamKeluar: parseApiDate(json['jamKeluar']),
      lokasiMasuk: _string(json['lokasiMasuk']) ?? '',
      lokasiKeluar: _string(json['lokasiKeluar']) ?? '',
      catatanMasuk: _string(json['catatanMasuk']) ?? '',
      catatanKeluar: _string(json['catatanKeluar']) ?? '',
      submittedAt: parseApiDate(json['created']),
      attachments: approvalAttachmentsFrom(json),
    );
  }

  AttendanceRequest toEntity() {
    return AttendanceRequest(
      id: id,
      reason: reason,
      jamMasuk: jamMasuk,
      jamKeluar: jamKeluar,
      lokasiMasuk: lokasiMasuk,
      lokasiKeluar: lokasiKeluar,
      catatanMasuk: catatanMasuk,
      catatanKeluar: catatanKeluar,
      submittedAt: submittedAt,
      attachments: attachments,
    );
  }
}

/// One step of `/api/attendance/manual/{id}/approval-history`.
class ApprovalStepDto {
  const ApprovalStepDto({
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

  factory ApprovalStepDto.fromJson(Map<String, dynamic> json) {
    return ApprovalStepDto(
      id: _string(json['id']) ?? '',
      stepLevel: _int(json['stepLevel']),
      action: _string(json['action']) ?? '',
      notes: _string(json['notes']),
      actionAt: parseApiDate(json['actionAt']),
    );
  }

  ApprovalStep toEntity() {
    final status = approvalStatusFrom(action);
    return ApprovalStep(
      approverName: approvalApproverName(notes),
      status: status,
      decidedAt: status == LeaveStatus.pending ? null : actionAt,
      note: notes,
      stepLevel: stepLevel,
      historyId: id,
    );
  }
}

/// One row of `/api/approval/history`.
class ApprovalHistoryDto {
  const ApprovalHistoryDto({
    required this.historyId,
    required this.documentId,
    required this.documentType,
    required this.approverName,
    required this.status,
    required this.stepLevel,
    required this.decidedAt,
    required this.note,
  });

  final String historyId;
  final String documentId;
  final ApprovalDocumentType documentType;
  final String approverName;
  final LeaveStatus status;
  final int stepLevel;
  final DateTime? decidedAt;
  final String? note;

  factory ApprovalHistoryDto.fromJson(Map<String, dynamic> json) {
    final leaveId = _string(json['swapLeaveRequestId']);
    final overtimeId = _string(json['swapOvertimeRequestId']);
    final attendanceId = _string(json['swapAbsensiManualRequestId']);
    final type = leaveId != null
        ? ApprovalDocumentType.leave
        : overtimeId != null
        ? ApprovalDocumentType.overtime
        : attendanceId != null
        ? ApprovalDocumentType.attendance
        : ApprovalDocumentType.unknown;
    final notes = _string(json['notes']);
    final status = approvalStatusFrom(json['action']);
    return ApprovalHistoryDto(
      historyId: _string(json['id']) ?? '',
      documentId: leaveId ?? overtimeId ?? attendanceId ?? '',
      documentType: type,
      approverName: approvalApproverName(notes),
      status: status,
      stepLevel: _int(json['stepLevel']),
      decidedAt: status == LeaveStatus.pending
          ? null
          : parseApiDate(json['actionAt']),
      note: notes,
    );
  }

  ApprovalHistoryEntry toEntity() {
    return ApprovalHistoryEntry(
      historyId: historyId,
      documentId: documentId,
      documentType: documentType,
      approverName: approverName,
      status: status,
      stepLevel: stepLevel,
      decidedAt: decidedAt,
      note: note,
    );
  }
}

/// Result of `POST /api/approval/{historyId}/approve|reject`.
class ApprovalDecisionResultDto {
  const ApprovalDecisionResultDto({
    required this.historyId,
    required this.action,
    required this.documentStatus,
    required this.message,
    required this.finalStep,
    required this.stepLevel,
  });

  final String historyId;
  final String action;
  final LeaveStatus documentStatus;
  final String message;
  final bool finalStep;
  final int stepLevel;

  factory ApprovalDecisionResultDto.fromJson(
    Map<String, dynamic> json, {
    String envelopeMessage = '',
  }) {
    return ApprovalDecisionResultDto(
      historyId: _string(json['historyId']) ?? '',
      action: _string(json['action']) ?? '',
      documentStatus: approvalStatusFrom(json['documentStatus']),
      message: _string(json['message']) ?? envelopeMessage,
      finalStep: json['finalStep'] == true,
      stepLevel: _int(json['stepLevel']),
    );
  }

  ApprovalDecisionResult toEntity() {
    return ApprovalDecisionResult(
      historyId: historyId,
      action: action,
      documentStatus: documentStatus,
      message: message,
      finalStep: finalStep,
      stepLevel: stepLevel,
    );
  }
}
