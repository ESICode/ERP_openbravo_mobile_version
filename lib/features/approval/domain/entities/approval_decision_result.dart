import '../../../leave/domain/entities/leave_request.dart';

/// Result of `POST /api/approval/{historyId}/approve|reject`.
class ApprovalDecisionResult {
  const ApprovalDecisionResult({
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
