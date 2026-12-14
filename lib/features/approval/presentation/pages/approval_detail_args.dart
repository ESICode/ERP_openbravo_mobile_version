import '../../domain/entities/pending_attendance_approval.dart';
import '../../domain/entities/pending_overtime_approval.dart';

/// Arguments for the overtime approval detail page.
///
/// [preview] is the queue row that opened the page, so the requester and the
/// document details render before `/api/overtime/{id}` finishes. [readOnly] is
/// set when the page was opened from Riwayat, where the decision is final.
class OvertimeApprovalDetailArgs {
  const OvertimeApprovalDetailArgs({this.preview, this.readOnly = false});

  final PendingOvertimeApproval? preview;
  final bool readOnly;
}

/// Arguments for the attendance approval detail page.
class AttendanceApprovalDetailArgs {
  const AttendanceApprovalDetailArgs({this.preview, this.readOnly = false});

  final PendingAttendanceApproval? preview;
  final bool readOnly;
}
