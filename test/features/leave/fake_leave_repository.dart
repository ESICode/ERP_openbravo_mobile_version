import 'package:hr_app/features/leave/domain/entities/leave_create_result.dart';
import 'package:hr_app/features/leave/domain/entities/leave_delegate.dart';
import 'package:hr_app/features/leave/domain/entities/leave_request.dart';
import 'package:hr_app/features/leave/domain/entities/pending_leave_approval.dart';
import 'package:hr_app/features/leave/domain/repositories/leave_repository.dart';

/// In-memory repository used by the leave widget tests.
class FakeLeaveRepository implements LeaveRepository {
  FakeLeaveRepository({
    this.requests = const [],
    this.detailValue,
    this.approvals = const [],
    List<PendingLeaveApproval> pending = const [],
    List<LeaveApproval> decided = const [],
    this.result,
    this.failure,
    this.decisionFailure,
    this.delegatesValue = const [],
    this.uploadedNames = const ['att_uploaded.pdf'],
    this.createValue,
    this.createMessage = '',
    this.createFailure,
  }) : pending = List.of(pending),
       decided = List.of(decided);

  final List<LeaveRequest> requests;
  final LeaveRequest? detailValue;
  final List<LeaveApproval> approvals;

  /// Mutable so [approve] and [reject] can move a row to [decided].
  final List<PendingLeaveApproval> pending;
  final List<LeaveApproval> decided;
  final ApprovalResult? result;

  /// Thrown by every call when set, to exercise the error states.
  final Object? failure;

  /// Thrown by [approve] and [reject] only.
  final Object? decisionFailure;

  final List<LeaveDelegate> delegatesValue;

  /// Names returned by [uploadAttachments].
  final List<String> uploadedNames;

  /// Returned by [create] when set; otherwise one is built from the arguments.
  final LeaveRequest? createValue;

  /// Backend message returned with the created request.
  final String createMessage;

  /// Thrown by [create] only.
  final Object? createFailure;

  DateTime? lastMonth;
  LeaveStatus? lastStatus;
  int myRequestLoads = 0;
  String? lastDetailId;
  String? lastHistoryId;
  String? lastDecision;
  String? lastNote;
  int pendingLoads = 0;

  DateTime? lastCreateStart;
  DateTime? lastCreateEnd;
  String? lastCreateTitle;
  String? lastCreateReason;
  String? lastCreateDelegateId;
  List<String>? lastCreateAttachments;
  int createCalls = 0;
  int uploadCalls = 0;
  int lastUploadedCount = 0;
  int delegateLoads = 0;

  void _maybeFail() {
    final error = failure;
    if (error != null) throw error;
  }

  @override
  Future<List<LeaveRequest>> myRequests({
    DateTime? month,
    LeaveStatus? status,
  }) async {
    lastMonth = month;
    lastStatus = status;
    myRequestLoads++;
    _maybeFail();
    return requests;
  }

  @override
  Future<List<LeaveDelegate>> delegates() async {
    delegateLoads++;
    _maybeFail();
    return delegatesValue;
  }

  @override
  Future<List<String>> uploadAttachments(
    List<LeaveAttachment> attachments,
  ) async {
    uploadCalls++;
    lastUploadedCount = attachments.length;
    _maybeFail();
    return uploadedNames;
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
    createCalls++;
    lastCreateStart = startDate;
    lastCreateEnd = endDate;
    lastCreateTitle = title;
    lastCreateReason = reason;
    lastCreateDelegateId = delegateUserId;
    lastCreateAttachments = attachmentNames;
    _maybeFail();
    final error = createFailure;
    if (error != null) throw error;

    final requestTitle = title == null || title.isEmpty
        ? (reason == null || reason.isEmpty ? 'Cuti' : reason)
        : title;

    final request =
        createValue ??
        LeaveRequest(
          id: 'leave-new',
          title: requestTitle,
          status: LeaveStatus.pending,
          submittedAt: DateTime.now(),
          startDate: startDate,
          endDate: endDate,
          totalDays: endDate.difference(startDate).inDays + 1,
          reason: reason ?? '',
        );
    return LeaveCreateResult(request: request, message: createMessage);
  }

  @override
  Future<LeaveRequest> detail(String id) async {
    lastDetailId = id;
    _maybeFail();
    final value = detailValue;
    if (value == null) throw StateError('no detail');
    return value;
  }

  @override
  Future<List<LeaveApproval>> approvalHistory(String id) async {
    _maybeFail();
    return approvals;
  }

  @override
  Future<List<PendingLeaveApproval>> pendingApprovals() async {
    pendingLoads++;
    _maybeFail();
    return pending;
  }

  @override
  Future<ApprovalResult> approve(String historyId, {String? notes}) async {
    lastHistoryId = historyId;
    lastDecision = 'approve';
    lastNote = notes;
    _maybeFail();
    final error = decisionFailure;
    if (error != null) throw error;
    _moveFromPending(historyId, LeaveStatus.approved, notes);
    return result ??
        ApprovalResult(
          historyId: historyId,
          action: 'APPROVED',
          documentStatus: LeaveStatus.approved,
          message: 'Pengajuan disetujui.',
          finalStep: true,
        );
  }

  @override
  Future<ApprovalResult> reject(String historyId, {String? notes}) async {
    lastHistoryId = historyId;
    lastDecision = 'reject';
    lastNote = notes;
    _maybeFail();
    final error = decisionFailure;
    if (error != null) throw error;
    _moveFromPending(historyId, LeaveStatus.rejected, notes);
    return result ??
        ApprovalResult(
          historyId: historyId,
          action: 'REJECTED',
          documentStatus: LeaveStatus.rejected,
          message: 'Pengajuan ditolak.',
          finalStep: true,
        );
  }

  void _moveFromPending(String historyId, LeaveStatus status, String? notes) {
    final index = pending.indexWhere((item) => item.historyId == historyId);
    if (index < 0) return;
    final item = pending.removeAt(index);
    decided.add(
      LeaveApproval(
        approverName: 'Atasan langsung',
        status: status,
        decidedAt: DateTime.now(),
        note: notes,
        stepLevel: item.stepLevel,
        historyId: item.historyId,
        documentId: item.documentId,
      ),
    );
  }

  @override
  Future<List<LeaveApproval>> decidedHistory() async {
    _maybeFail();
    return decided;
  }
}
