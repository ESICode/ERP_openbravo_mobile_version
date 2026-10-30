/// Openbravo JSON REST endpoints, relative to [Env.baseUrl].
abstract final class ApiEndpoints {
  /// `ADUser` is the signed-in user record used for authentication.
  static const String users = '/org.openbravo.service.json.jsonrest/ADUser';

  /// Form login that issues the `JSESSIONID` cookie (session auth mode).
  static const String login = '/security/Login';

  static String user(String id) => '$users/$id';
}
