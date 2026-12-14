import '../entities/approval_decision_result.dart';
import '../entities/approval_history_entry.dart';
import '../entities/pending_attendance_approval.dart';
import '../entities/pending_overtime_approval.dart';

/// Approval queues and shared decision endpoints.
abstract interface class ApprovalRepository {
  Future<List<PendingOvertimeApproval>> pendingOvertime();

  Future<List<PendingAttendanceApproval>> pendingAttendance();

  Future<AttendanceRequest> attendanceDetail(String id);

  /// Approval chain of one manual-attendance document.
  Future<List<ApprovalStep>> attendanceApprovalHistory(String id);

  /// Documents the signed-in approver has already processed.
  Future<List<ApprovalHistoryEntry>> history();

  Future<ApprovalDecisionResult> approve(String historyId, {String? notes});

  Future<ApprovalDecisionResult> reject(String historyId, {String? notes});
}
