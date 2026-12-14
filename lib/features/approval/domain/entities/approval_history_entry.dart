import '../../../../core/l10n/app_strings.dart';
import '../../../leave/domain/entities/leave_request.dart';

/// Which document an approval history row belongs to.
enum ApprovalDocumentType { leave, overtime, attendance, unknown }

/// One step in an attendance approval chain.
class ApprovalStep {
  const ApprovalStep({
    required this.approverName,
    required this.status,
    this.decidedAt,
    this.note,
    this.stepLevel = 0,
    this.historyId,
  });

  final String approverName;
  final LeaveStatus status;
  final DateTime? decidedAt;
  final String? note;
  final int stepLevel;
  final String? historyId;
}

/// One row of `/api/approval/history`.
class ApprovalHistoryEntry {
  const ApprovalHistoryEntry({
    required this.historyId,
    required this.documentId,
    required this.documentType,
    required this.approverName,
    required this.status,
    required this.stepLevel,
    this.decidedAt,
    this.note,
  });

  final String historyId;
  final String documentId;
  final ApprovalDocumentType documentType;
  final String approverName;
  final LeaveStatus status;
  final int stepLevel;
  final DateTime? decidedAt;
  final String? note;
}

LeaveStatus approvalStatusFrom(Object? value) {
  switch (value is String ? value.trim().toUpperCase() : null) {
    case 'AP':
    case 'APPROVED':
      return LeaveStatus.approved;
    case 'RJ':
    case 'REJECTED':
      return LeaveStatus.rejected;
    case 'CANCELLED':
      return LeaveStatus.cancelled;
    default:
      return LeaveStatus.pending;
  }
}

String approvalApproverName(String? notes) {
  if (notes == null) return AppStrings.leaveApproverFallback;
  for (final prefix in const [
    'Disetujui oleh ',
    'Ditolak oleh ',
    'Menunggu persetujuan ',
  ]) {
    if (notes.startsWith(prefix) && notes.length > prefix.length) {
      return notes.substring(prefix.length).trim();
    }
  }
  return AppStrings.leaveApproverFallback;
}
