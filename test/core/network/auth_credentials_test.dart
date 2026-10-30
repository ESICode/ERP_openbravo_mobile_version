import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/core/network/credential_store.dart';
import 'package:hr_app/core/network/interceptors/auth_interceptor.dart';

class _CapturingAdapter implements HttpClientAdapter {
  String? authorization;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    authorization = options.headers['Authorization'] as String?;
    return ResponseBody.fromString(
      '{}',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('ready completes with the deferred startup load', () async {
    final store = CredentialStore();
    final load = Completer<void>();
    store.awaitStartupLoad(load.future);

    expect(store.hasCredentials, isFalse);

    store.set(username: 'Openbravo', password: 'secret');
    load.complete();
    await store.ready;

    expect(
      store.basicHeader,
      CredentialStore.basicHeaderFor('Openbravo', 'secret'),
    );
  });

  test('a failed startup load still completes ready', () async {
    final store = CredentialStore();
    store.awaitStartupLoad(Future<void>.error(StateError('keystore')));

    await store.ready;

    expect(store.hasCredentials, isFalse);
  });

  test('the first request waits for the startup credential load', () async {
    final credentials = CredentialStore();
    final load = Completer<void>();
    credentials.awaitStartupLoad(load.future);

    final adapter = _CapturingAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://erp.test'))
      ..httpClientAdapter = adapter
      ..interceptors.add(AuthInterceptor(credentials));

    final request = dio.get<Object?>('/api');

    // The interceptor must hold the request while the keystore read is still
    // pending, otherwise the ERP would answer 401 and sign the user out.
    await Future<void>.delayed(Duration.zero);
    expect(adapter.authorization, isNull);

    credentials.set(username: 'Openbravo', password: 'secret');
    load.complete();
    await request;

    expect(
      adapter.authorization,
      CredentialStore.basicHeaderFor('Openbravo', 'secret'),
    );
  });
}
