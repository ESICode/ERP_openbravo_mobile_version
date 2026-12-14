import '../../config/api_facade.dart';

/// Overtime endpoints, rooted at the API host.
abstract final class OvertimeEndpoints {
  static const String _root = '/api/overtime';

  /// The signed-in employee's overtime requests, with optional filters.
  static String get mine => ApiFacade.api('$_root/my');

  /// Submits a new overtime request. The server derives the total duration.
  static String get create => ApiFacade.api(_root);

  static String detail(Object id) =>
      ApiFacade.api('$_root/${ApiFacade.segment(id)}');

  static String approvalHistory(Object id) =>
      ApiFacade.api('$_root/${ApiFacade.segment(id)}/approval-history');
}
