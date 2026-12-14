import '../../config/api_facade.dart';

/// Openbravo JSON REST endpoints, rooted at `ERP_BASE_URL`.
abstract final class ErpEndpoints {
  static const String _root = '/org.openbravo.service.json.jsonrest';

  /// `ADUser` is the signed-in user record used for authentication.
  static String get adminUser => ApiFacade.erp('$_root/ADUser');

  static String user(Object id) =>
      ApiFacade.erp('$_root/ADUser/${ApiFacade.segment(id)}');

  /// Form login that issues the `JSESSIONID` cookie (session auth mode).
  static String get formLogin => ApiFacade.erp('/security/Login');
}
