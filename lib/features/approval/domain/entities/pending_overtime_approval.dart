import '../../../../core/l10n/app_strings.dart';
import 'approval_attachment.dart';

/// One overtime document in the approver queue
/// (`GET /api/approval/pending/overtime`).
class PendingOvertimeApproval {
  const PendingOvertimeApproval({
    required this.historyId,
    required this.documentId,
    required this.requesterName,
    required this.overtimeDate,
    required this.submittedAt,
    required this.reason,
    this.title = '',
    this.documentNo = '',
    this.duration = Duration.zero,
    this.breakDuration = Duration.zero,
    this.afterWorkDuration = Duration.zero,
    this.afterBreakDuration = Duration.zero,
    this.beforeWorkDuration = Duration.zero,
    this.beforeBreakDuration = Duration.zero,
    this.stepLevel = 1,
    this.attachments = const [],
  });

  final String historyId;
  final String documentId;
  final String documentNo;
  final String requesterName;
  final DateTime overtimeDate;
  final DateTime submittedAt;
  final String reason;

  /// Jam lembur's `title` (`judul lembur`); the queue card shows this instead
  /// of the free-text reason.
  final String title;
  final Duration duration;
  final Duration breakDuration;
  final Duration afterWorkDuration;
  final Duration afterBreakDuration;
  final Duration beforeWorkDuration;
  final Duration beforeBreakDuration;
  final int stepLevel;
  final List<ApprovalAttachment> attachments;

  String get displayTitle {
    final value = title.trim();
    return value.isNotEmpty ? value : reason.trim();
  }

  String get durationLabel => _formatDuration(duration);

  static String _formatDuration(Duration value) {
    if (value <= Duration.zero) return AppStrings.overtimeEmptyValue;
    final hours = value.inHours.toString().padLeft(2, '0');
    final minutes = (value.inMinutes % 60).toString().padLeft(2, '0');
    return '$hours Jam $minutes Menit';
  }
}
