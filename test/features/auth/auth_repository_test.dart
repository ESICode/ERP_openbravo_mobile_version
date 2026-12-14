import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/core/network/credential_store.dart';
import 'package:hr_app/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:hr_app/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:hr_app/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:hr_app/features/auth/domain/entities/auth_session.dart';

class _FakeLocalDataSource implements AuthLocalDataSource {
  _FakeLocalDataSource(this.session, {this.token});

  AuthSession? session;
  final String? token;
  int saves = 0;

  @override
  Future<AuthSession?> readSession() async => session;

  @override
  Future<void> saveSession(AuthSession value) async {
    session = value;
    saves++;
  }

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> saveToken(String token) async {}

  @override
  Future<({String username, String password})?> readCredentials() async => null;

  @override
  Future<void> saveCredentials({
    required String username,
    required String password,
  }) async {}

  @override
  Future<void> clear() async {
    session = null;
  }
}

class _FakeRemote extends AuthRemoteDataSource {
  _FakeRemote({this.onLogout}) : super(dio: Dio());

  final void Function()? onLogout;
  int logoutCalls = 0;

  @override
  Future<void> logout() async {
    logoutCalls++;
    onLogout?.call();
  }
}

const _stored = AuthSession(
  userId: '73A6A88BCB934BC18F5C95999D03E9E7',
  username: 'syelly@exmp.com',
  displayName: 'Syelly Nawilna',
);

AuthRepositoryImpl _repository(
  _FakeLocalDataSource local,
  CredentialStore credentials, {
  AuthRemoteDataSource? remote,
}) {
  return AuthRepositoryImpl(
    remote: remote ?? AuthRemoteDataSource(dio: Dio()),
    local: local,
    credentials: credentials,
  );
}

void main() {
  test('restore refreshes an old session from the stored token', () async {
    final token = _jwt({'name': 'Syelly Nawilna Imroatush Sholikha'});
    final local = _FakeLocalDataSource(_stored, token: token);
    final credentials = CredentialStore()..setToken(token);

    final restored = await _repository(local, credentials).restore();

    expect(restored?.displayName, 'Syelly Nawilna Imroatush Sholikha');
    expect(local.session?.displayName, 'Syelly Nawilna Imroatush Sholikha');
    expect(local.saves, 1);
  });

  test('restore leaves the session alone when no token is loaded', () async {
    final local = _FakeLocalDataSource(_stored);

    final restored = await _repository(local, CredentialStore()).restore();

    expect(restored?.displayName, 'Syelly Nawilna');
    expect(local.saves, 0);
  });

  test(
    'currentUser refreshes the identity after the credential load',
    () async {
      final token = _jwt({
        'name': 'Syelly Nawilna Imroatush Sholikha',
        'email': 'syelly@example.com',
      });
      final local = _FakeLocalDataSource(_stored, token: token);
      final credentials = CredentialStore()..setToken(token);

      final session = await _repository(local, credentials).currentUser();

      expect(session.displayName, 'Syelly Nawilna Imroatush Sholikha');
      expect(session.email, 'syelly@example.com');
      expect(local.session?.displayName, 'Syelly Nawilna Imroatush Sholikha');
      expect(local.saves, 1);
    },
  );

  test('currentUser does not rewrite a matching session', () async {
    final token = _jwt({'name': 'Syelly Nawilna'});
    final local = _FakeLocalDataSource(_stored, token: token);
    final credentials = CredentialStore()..setToken(token);

    await _repository(local, credentials).currentUser();

    expect(local.saves, 0);
  });

  test('logout revokes the token before clearing local state', () async {
    final remote = _FakeRemote();
    final local = _FakeLocalDataSource(_stored);
    final credentials = CredentialStore()..setToken('token');

    await _repository(local, credentials, remote: remote).logout();

    expect(remote.logoutCalls, 1);
    expect(credentials.hasToken, isFalse);
    expect(local.session, isNull);
  });

  test('an expired session skips the server logout', () async {
    final remote = _FakeRemote();
    final local = _FakeLocalDataSource(_stored);
    final credentials = CredentialStore()..setToken('token');

    await _repository(
      local,
      credentials,
      remote: remote,
    ).logout(notifyServer: false);

    expect(remote.logoutCalls, 0);
    expect(credentials.hasToken, isFalse);
    expect(local.session, isNull);
  });

  test('a failed server logout still clears the local session', () async {
    final remote = _FakeRemote(onLogout: () => throw StateError('offline'));
    final local = _FakeLocalDataSource(_stored);
    final credentials = CredentialStore()..setToken('token');

    await _repository(local, credentials, remote: remote).logout();

    expect(remote.logoutCalls, 1);
    expect(credentials.hasToken, isFalse);
    expect(local.session, isNull);
  });
}

String _jwt(Map<String, dynamic> claims) {
  String encode(Object value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  return '${encode({'alg': 'HS256', 'typ': 'JWT'})}.'
      '${encode(claims)}.'
      'signature';
}
