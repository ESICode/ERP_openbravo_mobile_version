import 'package:dio/dio.dart';

import '../../storage/response_cache.dart';

/// Caches successful GET responses in the account's SQLite database and serves
/// them back when the device is offline.
///
/// Writes (POST/PUT/PATCH/DELETE) are never cached or replayed: the user must
/// be online to submit, and a successful write invalidates the cached reads so
/// the next online load reflects the server's state.
class OfflineCacheInterceptor extends Interceptor {
  OfflineCacheInterceptor(this._cache);

  final ResponseCache _cache;

  /// Set `extra['skipOfflineCache'] = true` on requests that must not be cached
  /// (for example health checks).
  static const String skipCacheKey = 'skipOfflineCache';

  static bool _isGet(RequestOptions options) =>
      options.method.toUpperCase() == 'GET';

  static bool _isSuccess(int? status) =>
      status != null && status >= 200 && status < 300;

  /// Middleware failures can arrive as HTTP 200 with `status: ERROR`; those
  /// must not be cached or treated as a successful write.
  static bool _isSuccessfulBody(Object? data) {
    if (data is Map) {
      final status = data['status'];
      if (status is String && status.toUpperCase() != 'SUCCESS') return false;
    }
    return true;
  }

  static bool _isCacheable(RequestOptions options) {
    if (!_isGet(options)) return false;
    if (options.extra[skipCacheKey] == true) return false;
    final path = options.path.toLowerCase();
    if (path.contains('/api/files/')) return false;
    if (options.responseType == ResponseType.bytes ||
        options.responseType == ResponseType.stream) {
      return false;
    }
    return true;
  }

  static bool _isOfflineError(DioException error) {
    if (error.response != null) return false;
    return error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.transformTimeout ||
        error.type == DioExceptionType.unknown;
  }

  static String keyFor(RequestOptions options) => options.uri.toString();

  @override
  Future<void> onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) async {
    final options = response.requestOptions;
    final status = response.statusCode;
    final ok = _isSuccess(status) && _isSuccessfulBody(response.data);
    if (_isCacheable(options) && ok) {
      await _cache.write(
        key: keyFor(options),
        path: options.path,
        data: response.data,
        statusCode: status!,
      );
    } else if (!_isGet(options) &&
        ok &&
        !options.path.toLowerCase().contains('/api/files/')) {
      await _cache.clear();
    }
    handler.next(response);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (_isCacheable(err.requestOptions) && _isOfflineError(err)) {
      final cached = await _cache.read(keyFor(err.requestOptions));
      if (cached != null) {
        handler.resolve(
          Response<dynamic>(
            requestOptions: err.requestOptions,
            statusCode: cached.statusCode,
            data: cached.data,
            headers: Headers.fromMap({
              Headers.contentTypeHeader: [Headers.jsonContentType],
            }),
          ),
        );
        return;
      }
    }
    handler.next(err);
  }
}
