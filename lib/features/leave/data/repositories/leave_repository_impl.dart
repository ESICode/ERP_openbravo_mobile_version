import '../../domain/entities/leave_create_result.dart';
import '../../domain/entities/leave_delegate.dart';
import '../../domain/entities/leave_request.dart';
import '../../domain/entities/pending_leave_approval.dart';
import '../../domain/repositories/leave_repository.dart';
import '../datasources/leave_remote_datasource.dart';

class LeaveRepositoryImpl implements LeaveRepository {
  LeaveRepositoryImpl({required LeaveRemoteDataSource remote})
    : _remote = remote;

  final LeaveRemoteDataSource _remote;

  @override
  Future<List<LeaveRequest>> myRequests({
    DateTime? month,
    LeaveStatus? status,
  }) async {
    final rows = await _remote.myRequests(
      month: month,
      status: _codeFor(status),
    );
    return rows.map((row) => row.toEntity()).toList(growable: false);
  }

  @override
  Future<LeaveRequest> detail(String id) async {
    final row = await _remote.detail(id);
    return row.toEntity();
  }

  @override
  Future<List<LeaveDelegate>> delegates() async {
    final rows = await _remote.delegates();
    return rows.map((row) => row.toEntity()).toList(growable: false);
  }

  @override
  Future<List<String>> uploadAttachments(
    List<LeaveAttachment> attachments,
  ) async {
    final result = await _remote.uploadAttachments(attachments);
    return result.fileNames;
  }

  @override
  Future<LeaveCreateResult> create({
    required DateTime startDate,
    required DateTime endDate,
    String? title,
    String? reason,
    String? delegateUserId,
    List<String> attachmentNames = const [],
  }) async {
    return _remote.create(
      startDate: startDate,
      endDate: endDate,
      title: title,
      reason: reason,
      delegateUserId: delegateUserId,
      attachmentNames: attachmentNames,
    );
  }

  @override
  Future<List<LeaveApproval>> approvalHistory(String id) async {
    final rows = await _remote.approvalHistory(id);
    return _sorted(rows.map((row) => row.toEntity()));
  }

  @override
  Future<List<PendingLeaveApproval>> pendingApprovals() async {
    final rows = await _remote.pendingApprovals();
    return rows.map((row) => row.toEntity()).toList(growable: false);
  }

  @override
  Future<ApprovalResult> approve(String historyId, {String? notes}) async {
    final result = await _remote.decide(
      historyId: historyId,
      approve: true,
      notes: notes,
    );
    return result.toEntity();
  }

  @override
  Future<ApprovalResult> reject(String historyId, {String? notes}) async {
    final result = await _remote.decide(
      historyId: historyId,
      approve: false,
      notes: notes,
    );
    return result.toEntity();
  }

  @override
  Future<List<LeaveApproval>> decidedHistory() async {
    final rows = await _remote.decidedHistory();
    final steps = _sorted(rows.map((row) => row.toEntity()));
    return steps.reversed.toList(growable: false);
  }

  static List<LeaveApproval> _sorted(Iterable<LeaveApproval> steps) {
    final rows = steps.toList()
      ..sort((a, b) => a.stepLevel.compareTo(b.stepLevel));
    return List.unmodifiable(rows);
  }

  static LeaveStatusFilterCode? _codeFor(LeaveStatus? status) {
    return switch (status) {
      null => null,
      LeaveStatus.approved => LeaveStatusFilterCode.approved,
      LeaveStatus.rejected => LeaveStatusFilterCode.rejected,
      LeaveStatus.pending => LeaveStatusFilterCode.waiting,
      // Cancelled steps never reach `/my`, which filters whole documents.
      LeaveStatus.cancelled => null,
    };
  }
}
