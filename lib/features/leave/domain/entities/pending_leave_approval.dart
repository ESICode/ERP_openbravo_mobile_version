import 'leave_request.dart';

/// One document in the approver's queue (`GET /api/approval/pending/leave`).
class PendingLeaveApproval {
  const PendingLeaveApproval({
    required this.historyId,
    required this.documentId,
    required this.requesterName,
    required this.startDate,
    required this.endDate,
    required this.totalDays,
    required this.submittedAt,
    this.stepLevel = 1,
    this.documentNo = '',
    this.title = '',
    this.reason = '',
    this.delegateName,
    this.attachments = const [],
  });

  /// Identifies the approval step used by the approve/reject calls.
  final String historyId;

  /// The leave request behind the step; used to open the detail page.
  final String documentId;

  final String requesterName;

  /// Jenis cuti (`title` on the API); falls back to the reason.
  final String title;

  final DateTime startDate;
  final DateTime endDate;
  final int totalDays;
  final DateTime submittedAt;
  final int stepLevel;
  final String documentNo;
  final String reason;
  final String? delegateName;
  final List<LeaveAttachment> attachments;

  /// The leave type shown in the queue card.
  String get displayTitle => title.isNotEmpty ? title : reason;
}

/// Outcome of an approve or reject call.
class ApprovalResult {
  const ApprovalResult({
    required this.historyId,
    required this.action,
    required this.documentStatus,
    required this.message,
    required this.finalStep,
    this.stepLevel = 1,
  });

  final String historyId;
  final String action;
  final LeaveStatus documentStatus;
  final String message;
  final bool finalStep;
  final int stepLevel;
}
