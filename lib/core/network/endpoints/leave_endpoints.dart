import '../../config/api_facade.dart';

/// Leave endpoints, rooted at the API host.
abstract final class LeaveEndpoints {
  static const String _root = '/api/leave';

  /// The signed-in employee's leave requests, with optional filters.
  static String get mine => ApiFacade.api('$_root/my');

  /// Submits a new leave request. `totalDays` is computed by the server.
  static String get create => ApiFacade.api(_root);

  /// Delegates offered by the "Ajukan cuti baru" form.
  static String get delegates => ApiFacade.api('$_root/delegates');

  static String detail(Object id) =>
      ApiFacade.api('$_root/${ApiFacade.segment(id)}');

  static String approvalHistory(Object id) =>
      ApiFacade.api('$_root/${ApiFacade.segment(id)}/approval-history');
}
