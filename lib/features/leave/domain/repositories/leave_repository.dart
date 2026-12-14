import '../entities/leave_create_result.dart';
import '../entities/leave_delegate.dart';
import '../entities/leave_request.dart';
import '../entities/pending_leave_approval.dart';

/// Leave data for the signed-in employee and approver.
abstract interface class LeaveRepository {
  /// Requests for [month] (year and month) and [status]; both are optional.
  Future<List<LeaveRequest>> myRequests({DateTime? month, LeaveStatus? status});

  /// Delegates offered by the create form.
  Future<List<LeaveDelegate>> delegates();

  /// Uploads [attachments] and returns the file names to submit.
  Future<List<String>> uploadAttachments(List<LeaveAttachment> attachments);

  /// Submits a new request. `totalDays` is computed by the server.
  ///
  /// [title] is the leave type chosen in the form; the backend stores it as the
  /// document title. It is omitted when empty.
  Future<LeaveCreateResult> create({
    required DateTime startDate,
    required DateTime endDate,
    String? title,
    String? reason,
    String? delegateUserId,
    List<String> attachmentNames = const [],
  });

  Future<LeaveRequest> detail(String id);

  /// Approval chain of one request, ordered by `stepLevel`.
  Future<List<LeaveApproval>> approvalHistory(String id);

  /// Documents waiting for the signed-in approver.
  Future<List<PendingLeaveApproval>> pendingApprovals();

  Future<ApprovalResult> approve(String historyId, {String? notes});

  Future<ApprovalResult> reject(String historyId, {String? notes});

  /// Documents the signed-in approver has already processed.
  Future<List<LeaveApproval>> decidedHistory();
}
