import 'dart:typed_data';

/// State of a manual-attendance document returned by the middleware.
///
/// The API uses `WA` (waiting), `AP` (approved) and `RJ` (rejected); unknown
/// values are treated as waiting so a new backend status never hides a row.
enum AttendanceStatus { pending, approved, rejected }

AttendanceStatus attendanceStatusFrom(Object? value) {
  switch (value is String ? value.trim().toUpperCase() : null) {
    case 'AP':
    case 'APPROVED':
      return AttendanceStatus.approved;
    case 'RJ':
    case 'REJECTED':
      return AttendanceStatus.rejected;
    default:
      return AttendanceStatus.pending;
  }
}

/// Whether a clock time should be treated as filled.
///
/// The manual-attendance form uses `00:00` as the "not filled" sentinel, so a
/// clock at exactly midnight is hidden and its reason is not required.
bool attendanceClockIsSet(DateTime? value) {
  if (value == null) return false;
  return value.hour != 0 || value.minute != 0;
}

/// A supporting photo attached to a manual-attendance request.
class AttendanceAttachment {
  const AttendanceAttachment({
    required this.name,
    required this.mimeType,
    this.sizeBytes = 0,
    this.bytes,
    this.path,
    this.url,
  });

  final String name;
  final String mimeType;
  final int sizeBytes;

  /// Picked image bytes kept in memory for the upload.
  final Uint8List? bytes;

  /// Location of the copy stored on the device, if the user picked a file.
  final String? path;

  /// Public server URL (`GET /api/files/{fileName}`), when the attachment was
  /// returned by the API.
  final String? url;

  bool get isPdf =>
      mimeType == 'application/pdf' || name.toLowerCase().endsWith('.pdf');

  String get sizeLabel {
    if (sizeBytes <= 0) return '';
    if (sizeBytes < 1024) return '$sizeBytes B';
    final kb = sizeBytes / 1024;
    if (kb < 1024) {
      return kb >= 100 ? '${kb.round()} KB' : '${kb.toStringAsFixed(1)} KB';
    }
    return '${(kb / 1024).toStringAsFixed(1)} MB';
  }
}

/// One step of `/api/attendance/manual/{id}/approval-history`.
class AttendanceApprovalStep {
  const AttendanceApprovalStep({
    required this.id,
    required this.action,
    this.notes,
    this.actionAt,
    this.stepLevel = 0,
  });

  final String id;
  final String action;
  final String? notes;
  final DateTime? actionAt;
  final int stepLevel;

  bool get isApproved =>
      attendanceStatusFrom(action) == AttendanceStatus.approved;

  bool get isRejected =>
      attendanceStatusFrom(action) == AttendanceStatus.rejected;

  /// The approver's real note, or null when the backend only sent an automatic
  /// note such as `Ditolak oleh Budi`.
  String? get decisionNote {
    final text = notes?.trim() ?? '';
    if (text.isEmpty) return null;
    for (final prefix in const [
      'Disetujui oleh ',
      'Ditolak oleh ',
      'Menunggu persetujuan ',
    ]) {
      if (text.startsWith(prefix)) return null;
    }
    return text;
  }
}

/// One manual-attendance request (`/api/attendance/manual/my`).
class AttendanceRecord {
  const AttendanceRecord({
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
    this.approvals = const [],
  });

  final String id;

  /// Document number (`value` in the API), shown in logs and error messages.
  final String documentNo;

  /// `adUserId` of the employee who submitted the document.
  final String ownerId;

  /// The single justification required by `AbsensiManualCreateDto`.
  final String reason;

  /// Clock-in reason, `catatanMasuk` on the API.
  final String catatanMasuk;

  /// Clock-out reason, `catatanKeluar` on the API.
  final String catatanKeluar;

  /// Free-text locations, optional on the API and empty for this form.
  final String lokasiMasuk;
  final String lokasiKeluar;

  final DateTime? jamMasuk;
  final DateTime? jamKeluar;
  final DateTime created;
  final AttendanceStatus status;

  /// Label sent by the middleware; only used when [status] cannot be derived.
  final String statusLabel;

  /// Supporting photos returned by the API (`attachmentUrls`).
  final List<AttendanceAttachment> attachments;

  /// Approval chain, loaded lazily for approved/rejected rows.
  final List<AttendanceApprovalStep> approvals;

  /// Day the attendance belongs to.
  DateTime get date => jamMasuk ?? created;

  /// The reason shown under the clock-in time.
  String get displayReason =>
      catatanMasuk.trim().isNotEmpty ? catatanMasuk.trim() : reason;

  AttendanceApprovalStep? get lastApprovedStep {
    AttendanceApprovalStep? latest;
    for (final step in approvals) {
      if (!step.isApproved || step.actionAt == null) continue;
      if (latest == null || step.actionAt!.isAfter(latest.actionAt!)) {
        latest = step;
      }
    }
    return latest;
  }

  AttendanceApprovalStep? get lastRejectedStep {
    AttendanceApprovalStep? latest;
    for (final step in approvals) {
      if (!step.isRejected || step.actionAt == null) continue;
      if (latest == null || step.actionAt!.isAfter(latest.actionAt!)) {
        latest = step;
      }
    }
    return latest;
  }

  AttendanceRecord copyWith({
    List<AttendanceAttachment>? attachments,
    List<AttendanceApprovalStep>? approvals,
  }) {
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
      attachments: attachments ?? this.attachments,
      approvals: approvals ?? this.approvals,
    );
  }
}

/// The created row plus the middleware's own success sentence.
class AttendanceCreateResult {
  const AttendanceCreateResult({required this.record, required this.message});

  final AttendanceRecord record;
  final String message;
}
