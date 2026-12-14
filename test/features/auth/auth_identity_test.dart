import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/features/auth/data/models/auth_identity.dart';
import 'package:hr_app/features/auth/data/models/jwt_claims.dart';
import 'package:hr_app/features/auth/domain/entities/auth_session.dart';

const _session = AuthSession(
  userId: 'api-user',
  username: 'syelly@exmp.com',
  displayName: 'Syelly Nawilna',
);

void main() {
  test('the JWT name wins over the login response name', () {
    final claims = JwtClaims.parse(
      _token({'name': 'Syelly Nawilna Imroatush Sholikha'}),
    );

    final session = withJwtIdentity(_session, claims);

    expect(session.displayName, 'Syelly Nawilna Imroatush Sholikha');
  });

  test('keeps the existing name when the token has none', () {
    final claims = JwtClaims.parse(_token({'userId': 'jwt-user'}));

    final session = withJwtIdentity(_session, claims);

    expect(session.displayName, 'Syelly Nawilna');
    expect(session.userId, 'api-user');
  });

  test('uses the token identity when the session is incomplete', () {
    final claims = JwtClaims.parse(
      _token({
        'name': 'Syelly Nawilna Imroatush Sholikha',
        'email': 'syelly@example.com',
        'sub': 'jwt-user',
      }),
    );

    final session = withJwtIdentity(
      const AuthSession(userId: '', username: '', displayName: ''),
      claims,
    );

    expect(session.userId, 'jwt-user');
    expect(session.displayName, 'Syelly Nawilna Imroatush Sholikha');
    expect(session.email, 'syelly@example.com');
  });

  test('returns the session unchanged without claims', () {
    expect(identical(withJwtIdentity(_session, null), _session), isTrue);
  });

  test('firstNonEmpty trims and skips blanks', () {
    expect(firstNonEmpty([null, '  ', ' Budi Santoso ']), 'Budi Santoso');
    expect(firstNonEmpty([null, '']), isNull);
  });
}

String _token(Map<String, dynamic> claims) {
  String encode(Object value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  return '${encode({'alg': 'HS256', 'typ': 'JWT'})}.'
      '${encode(claims)}.'
      'signature';
}
