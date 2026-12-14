import 'package:dio/dio.dart';
import 'package:logging/logging.dart';

/// Writes one line per request, response and failure to [_logger].
///
/// Replaces Dio's stock `LogInterceptor`, which prints request headers
/// verbatim. A Basic header is only base64 of `username:password`, so logging
/// it would put the password in logcat and in the log file — recoverable by
/// anyone reading either. Sensitive headers are redacted here instead.
class NetworkLogInterceptor extends Interceptor {
  NetworkLogInterceptor(this._logger);

  final Logger _logger;

  static const String _redacted = '<redacted>';
  static const Set<String> _sensitive = {
    'authorization',
    'cookie',
    'proxy-authorization',
    'set-cookie',
  };

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    _logger.fine('→ ${options.method} ${_target(options)}${_headers(options)}');
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    final options = response.requestOptions;
    _logger.fine('← ${response.statusCode} ${_target(options)}');
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final options = err.requestOptions;
    final status = err.response?.statusCode;
    _logger.warning('✗ ${status ?? err.type.name} ${_target(options)}');
    handler.next(err);
  }

  /// Path plus query, without the host: the host never changes and the query
  /// carries the `_where` filter that makes a login failure diagnosable.
  static String _target(RequestOptions options) {
    final uri = options.uri;
    return uri.hasQuery ? '${uri.path}?${uri.query}' : uri.path;
  }

  static String _headers(RequestOptions options) {
    if (options.headers.isEmpty) return '';
    final entries = options.headers.entries.map((entry) {
      final sensitive = _sensitive.contains(entry.key.toLowerCase());
      return '${entry.key}: ${sensitive ? _redacted : entry.value}';
    });
    return '\n    ${entries.join('\n    ')}';
  }
}
