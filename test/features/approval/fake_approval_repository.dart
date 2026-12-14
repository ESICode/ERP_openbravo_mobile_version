import 'package:hr_app/features/approval/domain/entities/approval_decision_result.dart';
import 'package:hr_app/features/approval/domain/entities/approval_history_entry.dart';
import 'package:hr_app/features/approval/domain/entities/pending_attendance_approval.dart';
import 'package:hr_app/features/approval/domain/entities/pending_overtime_approval.dart';
import 'package:hr_app/features/approval/domain/repositories/approval_repository.dart';
import 'package:hr_app/features/leave/domain/entities/leave_request.dart';

/// In-memory repository used by the approval widget tests.
class FakeApprovalRepository implements ApprovalRepository {
  FakeApprovalRepository({
    this.overtime = const [],
    this.attendance = const [],
    this.attendanceDetailValue,
    this.attendanceSteps = const [],
    this.historyValue = const [],
    this.result,
    this.failure,
    this.decisionFailure,
  });

  final List<PendingOvertimeApproval> overtime;
  final List<PendingAttendanceApproval> attendance;
  final AttendanceRequest? attendanceDetailValue;
  final List<ApprovalStep> attendanceSteps;
  final List<ApprovalHistoryEntry> historyValue;
  final ApprovalDecisionResult? result;

  /// Thrown by every call when set, to exercise the error states.
  final Object? failure;

  /// Thrown by [approve] and [reject] only.
  final Object? decisionFailure;

  int overtimeLoads = 0;
  int attendanceLoads = 0;
  int historyLoads = 0;
  String? lastAttendanceDetailId;
  String? lastHistoryId;
  String? lastDecision;
  String? lastNote;

  void _maybeFail() {
    final error = failure;
    if (error != null) throw error;
  }

  @override
  Future<List<PendingOvertimeApproval>> pendingOvertime() async {
    overtimeLoads++;
    _maybeFail();
    return overtime;
  }

  @override
  Future<List<PendingAttendanceApproval>> pendingAttendance() async {
    attendanceLoads++;
    _maybeFail();
    return attendance;
  }

  @override
  Future<AttendanceRequest> attendanceDetail(String id) async {
    lastAttendanceDetailId = id;
    _maybeFail();
    final value = attendanceDetailValue;
    if (value == null) throw StateError('no attendance detail');
    return value;
  }

  @override
  Future<List<ApprovalStep>> attendanceApprovalHistory(String id) async {
    _maybeFail();
    return attendanceSteps;
  }

  @override
  Future<List<ApprovalHistoryEntry>> history() async {
    historyLoads++;
    _maybeFail();
    return historyValue;
  }

  @override
  Future<ApprovalDecisionResult> approve(
    String historyId, {
    String? notes,
  }) async {
    lastHistoryId = historyId;
    lastDecision = 'approve';
    lastNote = notes;
    _maybeFail();
    final error = decisionFailure;
    if (error != null) throw error;
    return result ??
        ApprovalDecisionResult(
          historyId: historyId,
          action: 'APPROVED',
          documentStatus: LeaveStatus.approved,
          message: 'Pengajuan disetujui.',
          finalStep: true,
        );
  }

  @override
  Future<ApprovalDecisionResult> reject(
    String historyId, {
    String? notes,
  }) async {
    lastHistoryId = historyId;
    lastDecision = 'reject';
    lastNote = notes;
    _maybeFail();
    final error = decisionFailure;
    if (error != null) throw error;
    return result ??
        ApprovalDecisionResult(
          historyId: historyId,
          action: 'REJECTED',
          documentStatus: LeaveStatus.rejected,
          message: 'Pengajuan ditolak.',
          finalStep: true,
        );
  }
}
