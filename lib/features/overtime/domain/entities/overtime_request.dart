import 'dart:typed_data';

import '../../../../core/l10n/app_strings.dart';

/// An overtime request shown on the Lembur pages.
///
/// `CANCELLED` only appears on an approval step after a rejection, never on the
/// document itself.
enum OvertimeStatus { approved, rejected, pending, cancelled }

/// A supporting document attached to an overtime request.
///
/// A file picked from the device is copied into app-private storage; [path]
/// points at that copy and [bytes] is kept only for the current session. A file
/// that lives on the middleware server has a public [url] instead.
class OvertimeAttachment {
  const OvertimeAttachment({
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

/// One approver's decision on an overtime request.
///
/// A request passes through several approvers, so [OvertimeRequest.approvals]
/// is a list. A pending approver has no [decidedAt] yet.
class OvertimeApproval {
  const OvertimeApproval({
    required this.approverName,
    required this.status,
    this.decidedAt,
    this.note,
    this.stepLevel = 0,
    this.historyId,
  });

  final String approverName;
  final OvertimeStatus status;
  final DateTime? decidedAt;
  final String? note;

  /// 1-based position in the approval chain (`stepLevel` in the API).
  final int stepLevel;

  /// Identifier of this approval step, when the API provides one.
  final String? historyId;
}

class OvertimeRequest {
  const OvertimeRequest({
    required this.id,
    required this.status,
    required this.date,
    required this.title,
    required this.duration,
    required this.breakDuration,
    required this.reason,
    this.afterWorkDuration = Duration.zero,
    this.afterBreakDuration = Duration.zero,
    this.beforeWorkDuration = Duration.zero,
    this.beforeBreakDuration = Duration.zero,
    this.submittedAt,
    this.approvals = const [],
    this.attachments = const [],
    this.ownerId = '',
  });

  final String id;
  final OvertimeStatus status;

  /// The day the overtime starts (`Tanggal mulai`).
  final DateTime date;

  /// Free-text overtime title chosen by the employee (`Judul lembur`).
  final String title;

  final Duration duration;
  final Duration breakDuration;

  /// Overtime and rest minutes for the after-schedule side.
  ///
  /// The API sends the work time plus its break in `afterScheduleOut`, so the
  /// two values are split again for the detail rows.
  final Duration afterWorkDuration;
  final Duration afterBreakDuration;

  /// Overtime and rest minutes for the before-schedule side.
  final Duration beforeWorkDuration;
  final Duration beforeBreakDuration;

  final String reason;

  /// Submission timestamp, when the API provides one.
  final DateTime? submittedAt;

  final List<OvertimeApproval> approvals;

  /// Supporting documents picked by the employee, in the order they were added.
  final List<OvertimeAttachment> attachments;

  /// `adUserId` of the employee who created the document.
  final String ownerId;

  /// `02 Jam 30 Menit`, or `-` when the API reports no duration.
  String get durationLabel => _formatDuration(duration);

  /// Rest break label for the combined duration, `-` when empty.
  String get breakLabel => _formatDuration(breakDuration);

  /// After-schedule overtime, `-` when the side has no overtime.
  String get afterWorkLabel => _formatDuration(afterWorkDuration);

  /// After-schedule rest break, `-` when empty.
  String get afterBreakLabel => _formatDuration(afterBreakDuration);

  /// Before-schedule overtime, `-` when the side has no overtime.
  String get beforeWorkLabel => _formatDuration(beforeWorkDuration);

  /// Before-schedule rest break, `-` when empty.
  String get beforeBreakLabel => _formatDuration(beforeBreakDuration);

  /// The first approver who has not decided yet, used for the card note.
  OvertimeApproval? get pendingApproval {
    for (final approval in approvals) {
      if (approval.status == OvertimeStatus.pending) return approval;
    }
    return null;
  }

  /// `00 Jam 00 Menit` would read like a real duration, so an empty value is
  /// shown as `-` instead.
  static String _formatDuration(Duration value) {
    if (value <= Duration.zero) return AppStrings.overtimeEmptyValue;
    final hours = value.inHours.toString().padLeft(2, '0');
    final minutes = (value.inMinutes % 60).toString().padLeft(2, '0');
    return '$hours Jam $minutes Menit';
  }
}
