import '../../config/api_facade.dart';

/// Approval queues and decisions, rooted at the API host.
abstract final class ApprovalEndpoints {
  static const String _root = '/api/approval';

  /// Leave documents waiting for the signed-in approver.
  static String get pendingLeave => ApiFacade.api('$_root/pending/leave');

  /// Overtime documents waiting for the signed-in approver.
  static String get pendingOvertime => ApiFacade.api('$_root/pending/overtime');

  /// Manual attendance documents waiting for the signed-in approver.
  static String get pendingAttendance =>
      ApiFacade.api('$_root/pending/attendance');

  /// Documents the signed-in approver has already processed.
  static String get history => ApiFacade.api('$_root/history');

  static String approve(Object historyId) =>
      ApiFacade.api('$_root/${ApiFacade.segment(historyId)}/approve');

  static String reject(Object historyId) =>
      ApiFacade.api('$_root/${ApiFacade.segment(historyId)}/reject');
}
