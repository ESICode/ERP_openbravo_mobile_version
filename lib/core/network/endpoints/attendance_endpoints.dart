import '../../config/api_facade.dart';

/// Manual-attendance and clock endpoints, rooted at the API host.
abstract final class AttendanceEndpoints {
  static const String _root = '/api/attendance/manual';

  /// The signed-in employee's manual-attendance requests, with optional
  /// `month`, `year` and `status` filters.
  static String get mine => ApiFacade.api('$_root/my');

  /// Submits a new manual-attendance request.
  static String get create => ApiFacade.api(_root);

  /// Records a dashboard clock-in/clock-out with a selfie and coordinates.
  static String get clock => ApiFacade.api('/api/attendance/clock');

  /// Today's clock-in/clock-out record shown on the dashboard.
  static String get today => ApiFacade.api('/api/attendance/today');

  static String detail(Object id) =>
      ApiFacade.api('$_root/${ApiFacade.segment(id)}');

  static String approvalHistory(Object id) =>
      ApiFacade.api('$_root/${ApiFacade.segment(id)}/approval-history');
}
