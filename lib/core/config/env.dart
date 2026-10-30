/// Compile-time configuration.
///
/// Nothing here is secret at rest: `--dart-define` values are embedded in the
/// binary. They only exist so a build can point at a different ERP instance.
///
/// Example:
/// ```
/// flutter run \
///   --dart-define=ERP_USERNAME=me \
///   --dart-define=ERP_PASSWORD=secret
/// ```
abstract final class Env {
  static const String baseUrl = String.fromEnvironment(
    'ERP_BASE_URL',
    defaultValue: 'https://erp.edifly-dev.com/btv',
  );

  static const String username = String.fromEnvironment('ERP_USERNAME');
  static const String password = String.fromEnvironment('ERP_PASSWORD');

  /// `basic` sends an `Authorization` header with every request (the REST
  /// endpoint advertises a Basic challenge).
  ///
  /// `session` posts the credentials to the form login and then relies on the
  /// persisted `JSESSIONID` cookie.
  static const String authMode = String.fromEnvironment(
    'ERP_AUTH_MODE',
    defaultValue: 'basic',
  );

  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 20);

  static bool get hasStaticCredentials =>
      username.isNotEmpty && password.isNotEmpty;

  static bool get useFormLogin => authMode == 'session';
}
