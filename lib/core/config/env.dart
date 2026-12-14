import 'api_base_url.dart';

/// Compile-time configuration.
///
/// Every value is supplied by the build, normally from the local `.env` file:
///
/// ```
/// flutter run --dart-define-from-file=.env
/// flutter build apk --dart-define-from-file=.env
/// ```
///
/// Nothing here is secret at rest: `--dart-define` values are embedded in the
/// binary. No host is hardcoded, so a build without `.env` is unconfigured and
/// [isConfigured] is `false`; `main()` shows a setup screen instead of starting
/// an app whose every request would fail.
abstract final class Env {
  static const String _erpBaseUrl = String.fromEnvironment('ERP_BASE_URL');
  static const String _apiBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String _apiScheme = String.fromEnvironment('API_SCHEME');
  static const String _apiHost = String.fromEnvironment('API_HOST');
  static const String _apiPort = String.fromEnvironment('API_PORT');

  /// ERP (Openbravo JSON REST) host, e.g. `https://erp.example.com/btv`.
  static String get baseUrl => stripTrailingSlashes(_erpBaseUrl);

  /// Middleware that serves leave, attendance, overtime, files and `/api/*`.
  ///
  /// A full `API_BASE_URL` wins; otherwise it is composed from `API_SCHEME`,
  /// `API_HOST` and `API_PORT`. Empty when none of them is configured.
  static String get apiBaseUrl => buildApiBaseUrl(
    override: _apiBaseUrl,
    scheme: _apiScheme,
    host: _apiHost,
    port: _apiPort,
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

  /// Keys the build is still missing, in the order `.env` lists them.
  ///
  /// The ERP host is only needed by the ERP form login (`ERP_AUTH_MODE=session`).
  /// Basic authentication goes to the middleware and every later request carries
  /// its token, so a build without `ERP_BASE_URL` can still sign in.
  static List<String> get missingKeys {
    final missing = <String>[];
    if (useFormLogin && baseUrl.isEmpty) missing.add('ERP_BASE_URL');
    if (apiBaseUrl.isEmpty) missing.add('API_BASE_URL (or API_HOST/API_PORT)');
    return missing;
  }

  /// Whether the build supplied enough configuration for its authentication
  /// mode.
  static bool get isConfigured => missingKeys.isEmpty;
}
