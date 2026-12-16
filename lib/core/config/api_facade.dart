import 'env.dart';

/// Facade over the build-time API configuration.
///
/// Feature code never reads [Env] to build a URL: it asks this facade, which
/// hides where the host comes from and how a path is joined to it. Replacing
/// the configuration (or faking it in a test) therefore never reaches into the
/// domain layer.
abstract final class ApiFacade {
  /// ERP host, from `ERP_BASE_URL`.
  static String get erpBaseUrl => Env.baseUrl;

  /// Middleware host, from `API_BASE_URL` or `API_SCHEME`/`API_HOST`/`API_PORT`.
  ///
  /// Falls back to the built-in middleware address when the build supplies no
  /// override, so the app always has somewhere to call.
  static String get apiBaseUrl => Env.apiBaseUrl;

  /// Absolute URL on the ERP host: [path] is appended to [erpBaseUrl].
  static String erp(String path) => resolve(erpBaseUrl, path);

  /// Absolute URL on the middleware host: [path] is appended to [apiBaseUrl].
  static String api(String path) => resolve(apiBaseUrl, path);

  /// Appends [path] to [baseUrl].
  ///
  /// An empty [baseUrl] keeps the path relative so unit tests can supply their
  /// own Dio base URL.
  static String resolve(String baseUrl, String path) {
    if (baseUrl.isEmpty) return path;
    return '$baseUrl$path';
  }

  /// Encodes one path segment, so ids and file names cannot break the URL.
  static String segment(Object value) => Uri.encodeComponent('$value');
}
