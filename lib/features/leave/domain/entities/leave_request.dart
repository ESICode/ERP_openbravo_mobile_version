import 'dart:typed_data';

/// A leave or permission request shown on the Pengajuan cuti page.
enum LeaveStatus { approved, rejected, pending, cancelled }

/// A supporting document attached to a leave request.
///
/// A file picked from the device is copied into app-private storage; [path]
/// points at that copy and [bytes] is kept only for the current session.
/// A file that lives on the middleware server has a public [url] instead. An
/// attachment with none of these is not downloadable.
class LeaveAttachment {
  const LeaveAttachment({
    required this.name,
    required this.mimeType,
    required this.sizeBytes,
    this.bytes,
    this.path,
    this.url,
  });

  final String name;
  final String mimeType;
  final int sizeBytes;
  final Uint8List? bytes;

  /// Location of the copy stored on the device, if the user picked a file.
  final String? path;

  /// Public server URL (`GET /api/files/{fileName}`), when the attachment was
  /// uploaded through the middleware.
  final String? url;

  bool get isPdf =>
      mimeType == 'application/pdf' || name.toLowerCase().endsWith('.pdf');

  String get sizeLabel {
    // Server attachments do not carry a size; the PDF omits it then.
    if (sizeBytes <= 0) return '';
    if (sizeBytes < 1024) return '$sizeBytes B';
    final kb = sizeBytes / 1024;
    if (kb < 1024) {
      return kb >= 100 ? '${kb.round()} KB' : '${kb.toStringAsFixed(1)} KB';
    }
    return '${(kb / 1024).toStringAsFixed(1)} MB';
  }
}

/// One approver's decision on a leave request.
///
/// A request passes through several approvers, so [LeaveRequest.approvals] is a
/// list. A pending approver has no [decidedAt] yet.
class LeaveApproval {
  const LeaveApproval({
    required this.approverName,
    required this.status,
    this.decidedAt,
    this.note,
    this.stepLevel = 0,
    this.historyId,
    this.approverId,
    this.documentId,
  });

  final String approverName;
  final LeaveStatus status;
  final DateTime? decidedAt;
  final String? note;

  /// 1-based position in the approval chain (`stepLevel` in the API).
  final int stepLevel;

  /// Identifier used to approve or reject this step.
  final String? historyId;

  final String? approverId;

  /// The leave document this step belongs to, when known.
  final String? documentId;
}

class LeaveRequest {
  const LeaveRequest({
    required this.id,
    required this.title,
    required this.status,
    required this.submittedAt,
    required this.startDate,
    required this.endDate,
    required this.totalDays,
    required this.reason,
    this.delegation,
    this.approvals = const [],
    this.attachment,
    this.attachments = const [],
    this.ownerId = '',
  });

  final String id;
  final String title;
  final LeaveStatus status;
  final DateTime submittedAt;
  final DateTime startDate;
  final DateTime endDate;
  final int totalDays;
  final String reason;
  final String? delegation;
  final List<LeaveApproval> approvals;

  /// `adUserId` of the employee who created the document. The employee list is
  /// filtered against the signed-in id so `/api/leave/my` cannot leak another
  /// account's rows when the middleware ignores the filter.
  final String ownerId;

  /// Legacy single attachment, kept for the create form and fixtures.
  final LeaveAttachment? attachment;

  /// Attachments returned by the middleware; empty for local requests.
  final List<LeaveAttachment> attachments;

  /// Every attachment, regardless of which field carried it.
  List<LeaveAttachment> get allAttachments {
    if (attachments.isNotEmpty) return attachments;
    final single = attachment;
    return single == null ? const [] : [single];
  }

  bool get hasDelegation => delegation != null && delegation!.trim().isNotEmpty;

  /// The last approver to act, used for the PDF signature block.
  LeaveApproval? get lastApproval => approvals.isEmpty ? null : approvals.last;

  /// Copy with the API approval chain, used when building the detail PDF.
  LeaveRequest copyWith({
    List<LeaveApproval>? approvals,
    List<LeaveAttachment>? attachments,
  }) {
    return LeaveRequest(
      id: id,
      title: title,
      status: status,
      submittedAt: submittedAt,
      startDate: startDate,
      endDate: endDate,
      totalDays: totalDays,
      reason: reason,
      delegation: delegation,
      approvals: approvals ?? this.approvals,
      attachment: attachment,
      attachments: attachments ?? this.attachments,
      ownerId: ownerId,
    );
  }
}
