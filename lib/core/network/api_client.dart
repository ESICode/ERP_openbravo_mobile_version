import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';

import '../config/env.dart';
import '../logging/app_log.dart';
import '../storage/response_cache.dart';
import 'credential_store.dart';
import 'interceptors/auth_interceptor.dart';
import 'interceptors/error_interceptor.dart';
import 'interceptors/log_interceptor.dart';
import 'interceptors/offline_cache_interceptor.dart';
import 'network_status.dart';
import 'unauthorized_handler.dart';

/// Builds a [Dio] with the shared interceptors.
///
/// [baseUrl] is optional because every endpoint now carries its own absolute
/// URL. Only the ERP client needs a base, and it passes [Env.baseUrl].
///
/// Interceptor order matters:
///  1. cookie jar  — must see the request before anything short-circuits it
///  2. auth        — attaches Basic credentials
///  3. offline     — answers cached GETs offline and blocks writes offline
///  4. errors      — maps `401` into the session-expired callback
///  5. log         — last, so it records the headers auth just added
Dio buildDio({
  required CookieJar? cookieJar,
  required CredentialStore credentials,
  required UnauthorizedHandler onUnauthorized,
  String? baseUrl,
  ResponseCache? responseCache,
  NetworkStatus? networkStatus,
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl ?? '',
      connectTimeout: Env.connectTimeout,
      receiveTimeout: Env.receiveTimeout,
      headers: const {'Accept': 'application/json'},
    ),
  );

  if (cookieJar != null) {
    dio.interceptors.add(CookieManager(cookieJar));
  }

  dio.interceptors.add(AuthInterceptor(credentials));
  if (responseCache != null || networkStatus != null) {
    dio.interceptors.add(
      OfflineCacheInterceptor(responseCache, networkStatus: networkStatus),
    );
  }
  dio.interceptors.add(ErrorInterceptor(onUnauthorized));

  // Requests and responses land at `fine`, failures at `warning`: a release
  // build persists the failures and nothing else.
  dio.interceptors.add(NetworkLogInterceptor(AppLog.of('http')));

  return dio;
}
