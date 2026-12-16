import 'api_base_url.dart';

/// Build configuration.
///
/// The app ships with a built-in middleware address, so a plain
/// `flutter run` or `flutter build` works without any extra setup. Builds for a
/// different server can override the address with `--dart-define` (or a
/// `--dart-define-from-file` file):
///
/// ```
/// flutter run --dart-define=API_HOST=10.0.0.5 --dart-define=API_PORT=8081
/// ```
///
/// Nothing here is secret at rest: `--dart-define` values are embedded in the
/// binary.
abstract final class Env {
  /// Middleware that serves leave, attendance, overtime, files and `/api/*`
  /// when the build supplies no override.
  ///
  /// Keep this in sync with the cleartext exception in
  /// `android/app/src/main/res/xml/network_security_config.xml` and the
  /// default host in `.github/workflows/ios-build.yml`.
  static const String defaultApiBaseUrl = 'http://192.168.242.47:8081';

  static const String _erpBaseUrl = String.fromEnvironment('ERP_BASE_URL');
  static const String _apiBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String _apiScheme = String.fromEnvironment('API_SCHEME');
  static const String _apiHost = String.fromEnvironment('API_HOST');
  static const String _apiPort = String.fromEnvironment('API_PORT');

  /// ERP (Openbravo JSON REST) host, e.g. `https://erp.example.com/btv`.
  ///
  /// Empty unless the build supplies `ERP_BASE_URL`; only the ERP form login
  /// (`ERP_AUTH_MODE=session`) needs it.
  static String get baseUrl => stripTrailingSlashes(_erpBaseUrl);

  /// Middleware that serves leave, attendance, overtime, files and `/api/*`.
  ///
  /// A full `API_BASE_URL` wins; otherwise it is composed from `API_SCHEME`,
  /// `API_HOST` and `API_PORT`. Falls back to [defaultApiBaseUrl] when the
  /// build supplies none of them.
  static String get apiBaseUrl {
    final configured = buildApiBaseUrl(
      override: _apiBaseUrl,
      scheme: _apiScheme,
      host: _apiHost,
      port: _apiPort,
    );
    return configured.isEmpty ? defaultApiBaseUrl : configured;
  }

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
