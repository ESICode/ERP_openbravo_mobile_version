import 'package:dio/dio.dart';

import '../../storage/response_cache.dart';
import '../network_status.dart';

/// Caches successful GET responses in the account's SQLite database and serves
/// them back when the device is offline.
///
/// When a [NetworkStatus] is supplied, requests are gated before they reach
/// the HTTP adapter: offline GETs are answered from the cache (or fail
/// immediately when there is no cached copy) and writes fail immediately with
/// a connection error, which the UI maps to the existing offline message.
///
/// Writes (POST/PUT/PATCH/DELETE) are never cached or replayed: the user must
/// be online to submit, and a successful write invalidates the cached reads so
/// the next online load reflects the server's state.
class OfflineCacheInterceptor extends Interceptor {
  OfflineCacheInterceptor(this._cache, {NetworkStatus? networkStatus})
    : _networkStatus = networkStatus;

  final ResponseCache? _cache;
  final NetworkStatus? _networkStatus;

  /// Set `extra['skipOfflineCache'] = true` on requests that must not be cached
  /// (for example health checks).
  static const String skipCacheKey = 'skipOfflineCache';

  /// Marks a response resolved from SQLite so response interceptors do not
  /// re-cache it or treat it as proof that the server is reachable.
  static const String servedFromCacheKey = 'offlineCacheHit';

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

  static Response<dynamic> _cachedResponse(
    RequestOptions options,
    CachedResponse cached,
  ) {
    return Response<dynamic>(
      requestOptions: options,
      statusCode: cached.statusCode,
      data: cached.data,
      headers: Headers.fromMap({
        Headers.contentTypeHeader: [Headers.jsonContentType],
      }),
    );
  }

  static DioException _offlineError(RequestOptions options) {
    return DioException.connectionError(
      requestOptions: options,
      reason: 'device is offline',
    );
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final status = _networkStatus;
    if (status is NetworkStatusRefresher) {
      // Re-check connectivity/reachability (throttled) before deciding whether
      // to hit the network, so a silent internet drop serves the cache
      // immediately instead of waiting for a request timeout.
      await status.refresh();
    }
    final offline = status != null && !status.isOnline;
    if (!offline) {
      handler.next(options);
      return;
    }

    if (_isCacheable(options)) {
      final cache = _cache;
      if (cache != null) {
        final cached = await cache.read(keyFor(options));
        if (cached != null) {
          options.extra[servedFromCacheKey] = true;
          handler.resolve(_cachedResponse(options, cached));
          return;
        }
      }
    }

    handler.reject(_offlineError(options));
  }

  @override
  Future<void> onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) async {
    final options = response.requestOptions;
    if (options.extra[servedFromCacheKey] == true) {
      handler.next(response);
      return;
    }

    final status = response.statusCode;
    if (status != null) _networkStatus?.markOnline();

    final cache = _cache;
    if (cache == null) {
      handler.next(response);
      return;
    }

    final ok = _isSuccess(status) && _isSuccessfulBody(response.data);
    if (_isCacheable(options) && ok) {
      await cache.write(
        key: keyFor(options),
        path: options.path,
        data: response.data,
        statusCode: status!,
      );
    } else if (!_isGet(options) &&
        ok &&
        !options.path.toLowerCase().contains('/api/files/')) {
      await cache.clear();
    }
    handler.next(response);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    if (err.response != null) {
      _networkStatus?.markOnline();
    } else if (_isOfflineError(err)) {
      _networkStatus?.markOffline();
    }

    final cache = _cache;
    if (cache != null &&
        options.extra[servedFromCacheKey] != true &&
        _isCacheable(options) &&
        _isOfflineError(err)) {
      final cached = await cache.read(keyFor(options));
      if (cached != null) {
        options.extra[servedFromCacheKey] = true;
        handler.resolve(_cachedResponse(options, cached));
        return;
      }
    }
    handler.next(err);
  }
}
