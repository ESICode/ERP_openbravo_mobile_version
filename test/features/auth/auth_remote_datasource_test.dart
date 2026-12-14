import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/core/error/failure.dart';
import 'package:hr_app/core/l10n/app_strings.dart';
import 'package:hr_app/core/network/endpoints/auth_endpoints.dart';
import 'package:hr_app/core/network/interceptors/auth_interceptor.dart';
import 'package:hr_app/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:hr_app/features/auth/domain/entities/auth_session.dart';

class _LoginAdapter implements HttpClientAdapter {
  _LoginAdapter(this.body, {this.statusCode = 200});

  final Map<String, dynamic> body;
  final int statusCode;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Future<({AuthSession session, String? token})> _validate({
  required Map<String, dynamic> data,
  String? token,
}) {
  final responseData = Map<String, dynamic>.of(data);
  if (token != null) responseData['token'] = token;

  final dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
    ..httpClientAdapter = _LoginAdapter({
      'status': 'SUCCESS',
      'data': responseData,
    });

  return AuthRemoteDataSource(dio: dio)
      .validate(username: 'fallback@example.com', password: 'secret');
}

void main() {
  test('uses the JWT name over the login response name', () async {
    final token = _jwt({
      'name': 'Syelly Nawilna Imroatush Sholikha',
      'userId': 'jwt-user',
    });

    final result = await _validate(
      data: {
        'userId': 'api-user',
        'username': 'syelly@exmp.com',
        'name': 'Syelly Nawilna',
      },
      token: token,
    );

    expect(result.session.displayName, 'Syelly Nawilna Imroatush Sholikha');
    // The login response's employee id is still preferred.
    expect(result.session.userId, 'api-user');
    expect(result.token, token);
  });

  test(
    'falls back to the login response name when the token has none',
    () async {
      final token = _jwt({'userId': 'jwt-user'});

      final result = await _validate(
        data: {
          'userId': 'api-user',
          'username': 'syelly@exmp.com',
          'name': 'Syelly Nawilna',
        },
        token: token,
      );

      expect(result.session.displayName, 'Syelly Nawilna');
    },
  );

  test(
    'falls back to the username when neither source names the user',
    () async {
      final result = await _validate(
        data: {'userId': 'api-user', 'username': 'syelly@exmp.com'},
      );

      expect(result.session.displayName, 'syelly@exmp.com');
    },
  );

  test('reads email and employee id from the token when omitted', () async {
    final token = _jwt({'email': 'syelly@example.com', 'sub': 'subject-user'});

    final result = await _validate(
      data: {'username': 'syelly@exmp.com'},
      token: token,
    );

    expect(result.session.email, 'syelly@example.com');
    expect(result.session.userId, 'subject-user');
  });

  test('ignores a malformed token and keeps the response identity', () async {
    final result = await _validate(
      data: {
        'userId': 'api-user',
        'username': 'syelly@exmp.com',
        'name': 'Syelly Nawilna',
      },
      token: 'not-a-jwt',
    );

    expect(result.session.displayName, 'Syelly Nawilna');
    expect(result.session.userId, 'api-user');
  });

  test('uses the backend message for a rejected login', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
      ..httpClientAdapter = _LoginAdapter({
        'status': 'ERROR',
        'message': 'Username atau kata sandi salah.',
      }, statusCode: 401);

    await expectLater(
      AuthRemoteDataSource(dio: dio)
          .validate(username: 'syelly@exmp.com', password: 'secret'),
      throwsA(
        isA<UnauthorizedFailure>().having(
          (failure) => failure.message,
          'message',
          'Username atau kata sandi salah.',
        ),
      ),
    );
  });

  test('falls back to the local text when the backend sends none', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
      ..httpClientAdapter = _LoginAdapter({'status': 'ERROR'}, statusCode: 401);

    await expectLater(
      AuthRemoteDataSource(dio: dio)
          .validate(username: 'syelly@exmp.com', password: 'secret'),
      throwsA(
        isA<UnauthorizedFailure>().having(
          (failure) => failure.message,
          'message',
          AppStrings.invalidCredentials,
        ),
      ),
    );
  });

  test('revokes the JWT with a best-effort POST to the middleware', () async {
    final adapter = _RecordingAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
      ..httpClientAdapter = adapter;

    await AuthRemoteDataSource(dio: dio).logout();

    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.uri.path, '/api/auth/logout');
    expect(Uri.parse(AuthEndpoints.logout).path, '/api/auth/logout');
    expect(request.extra[skipSessionExpiredKey], isTrue);
  });

  test('logout swallows a failed server call', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
      ..httpClientAdapter = _RecordingAdapter(statusCode: 500);

    await expectLater(AuthRemoteDataSource(dio: dio).logout(), completes);
  });
}

class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter({this.statusCode = 200});

  final int statusCode;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode({'status': 'SUCCESS', 'data': null}),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

String _jwt(Map<String, dynamic> claims) {
  String encode(Object value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  return '${encode({'alg': 'HS256', 'typ': 'JWT'})}.'
      '${encode(claims)}.'
      'signature';
}
