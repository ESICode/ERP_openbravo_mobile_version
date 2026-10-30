import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:flutter/foundation.dart';

import '../config/env.dart';
import 'credential_store.dart';
import 'interceptors/auth_interceptor.dart';
import 'interceptors/error_interceptor.dart';
import 'unauthorized_handler.dart';

/// Builds the single [Dio] instance used by every data source.
///
/// Interceptor order matters:
///  1. cookie jar  — must see the request before anything short-circuits it
///  2. auth        — attaches Basic credentials
///  3. errors      — maps `401` into the session-expired callback
Dio buildDio({
  required CookieJar? cookieJar,
  required CredentialStore credentials,
  required UnauthorizedHandler onUnauthorized,
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: Env.baseUrl,
      connectTimeout: Env.connectTimeout,
      receiveTimeout: Env.receiveTimeout,
      headers: const {'Accept': 'application/json'},
    ),
  );

  if (cookieJar != null) {
    dio.interceptors.add(CookieManager(cookieJar));
  }

  dio.interceptors.add(AuthInterceptor(credentials));
  dio.interceptors.add(ErrorInterceptor(onUnauthorized));

  if (kDebugMode) {
    dio.interceptors.add(
      LogInterceptor(requestBody: false, responseBody: false),
    );
  }

  return dio;
}
