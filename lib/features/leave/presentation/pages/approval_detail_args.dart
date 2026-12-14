import '../../domain/entities/pending_leave_approval.dart';

/// Arguments for the approver decision page.
///
/// [preview] lets the pending flow render the requester before the detail
/// request finishes. [readOnly] is set when the page was opened from Riwayat:
/// the decision has already been made, so the note field and actions must not
/// be shown.
class ApprovalDetailArgs {
  const ApprovalDetailArgs({this.preview, this.readOnly = false});

  final PendingLeaveApproval? preview;
  final bool readOnly;
}
