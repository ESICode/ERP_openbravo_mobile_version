import '../../../../core/l10n/app_strings.dart';
import 'approval_attachment.dart';

/// One manual-attendance document in the approver queue
/// (`GET /api/approval/pending/attendance`).
class PendingAttendanceApproval {
  const PendingAttendanceApproval({
    required this.historyId,
    required this.documentId,
    required this.requesterName,
    required this.submittedAt,
    required this.reason,
    this.documentNo = '',
    this.jamMasuk,
    this.jamKeluar,
    this.lokasiMasuk = '',
    this.lokasiKeluar = '',
    this.catatanMasuk = '',
    this.catatanKeluar = '',
    this.stepLevel = 1,
    this.attachments = const [],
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

  DateTime get attendanceDate => jamMasuk ?? submittedAt;

  String get title =>
      reason.trim().isEmpty ? AppStrings.attendanceFallbackTitle : reason;
}

/// Full manual-attendance document (`GET /api/attendance/manual/{id}`).
class AttendanceRequest {
  const AttendanceRequest({
    required this.id,
    required this.reason,
    this.jamMasuk,
    this.jamKeluar,
    this.lokasiMasuk = '',
    this.lokasiKeluar = '',
    this.catatanMasuk = '',
    this.catatanKeluar = '',
    this.submittedAt,
    this.attachments = const [],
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

  DateTime get attendanceDate => jamMasuk ?? submittedAt ?? DateTime.now();
}
