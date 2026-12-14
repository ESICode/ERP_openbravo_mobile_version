import '../../domain/entities/approval_decision_result.dart';
import '../../domain/entities/approval_history_entry.dart';
import '../../domain/entities/pending_attendance_approval.dart';
import '../../domain/entities/pending_overtime_approval.dart';
import '../../domain/repositories/approval_repository.dart';
import '../datasources/approval_remote_datasource.dart';

class ApprovalRepositoryImpl implements ApprovalRepository {
  ApprovalRepositoryImpl({required ApprovalRemoteDataSource remote})
    : _remote = remote;

  final ApprovalRemoteDataSource _remote;

  @override
  Future<List<PendingOvertimeApproval>> pendingOvertime() async {
    final rows = await _remote.pendingOvertime();
    return rows.map((row) => row.toEntity()).toList(growable: false);
  }

  @override
  Future<List<PendingAttendanceApproval>> pendingAttendance() async {
    final rows = await _remote.pendingAttendance();
    return rows.map((row) => row.toEntity()).toList(growable: false);
  }

  @override
  Future<AttendanceRequest> attendanceDetail(String id) async {
    final row = await _remote.attendanceDetail(id);
    return row.toEntity();
  }

  @override
  Future<List<ApprovalStep>> attendanceApprovalHistory(String id) async {
    final rows = await _remote.attendanceApprovalHistory(id);
    final steps = rows.map((row) => row.toEntity()).toList()
      ..sort((a, b) => a.stepLevel.compareTo(b.stepLevel));
    return List.unmodifiable(steps);
  }

  @override
  Future<List<ApprovalHistoryEntry>> history() async {
    final rows = await _remote.history();
    final entries = rows.map((row) => row.toEntity()).toList()
      ..sort((a, b) {
        final left = a.decidedAt;
        final right = b.decidedAt;
        if (left == null && right == null) return 0;
        if (left == null) return 1;
        if (right == null) return -1;
        return right.compareTo(left);
      });
    return List.unmodifiable(entries);
  }

  @override
  Future<ApprovalDecisionResult> approve(
    String historyId, {
    String? notes,
  }) async {
    final row = await _remote.decide(
      historyId: historyId,
      approve: true,
      notes: notes,
    );
    return row.toEntity();
  }

  @override
  Future<ApprovalDecisionResult> reject(
    String historyId, {
    String? notes,
  }) async {
    final row = await _remote.decide(
      historyId: historyId,
      approve: false,
      notes: notes,
    );
    return row.toEntity();
  }
}
