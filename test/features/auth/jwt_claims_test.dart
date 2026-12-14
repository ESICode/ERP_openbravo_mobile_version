import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/features/auth/data/models/jwt_claims.dart';

String _encode(Object value, {bool padded = false}) {
  final encoded = base64Url.encode(utf8.encode(jsonEncode(value)));
  return padded ? encoded : encoded.replaceAll('=', '');
}

String _token(Map<String, dynamic> claims, {bool padded = false}) =>
    '${_encode({'alg': 'HS256', 'typ': 'JWT'}, padded: padded)}.'
    '${_encode(claims, padded: padded)}.'
    'signature';

void main() {
  test('reads the display claims', () {
    final claims = JwtClaims.parse(
      _token({
        'sub': '73A6A88BCB934BC18F5C95999D03E9E7',
        'userId': '73A6A88BCB934BC18F5C95999D03E9E7',
        'name': 'Syelly Nawilna Imroatush Sholikha',
        'email': 'syelly@example.com',
      }),
    );

    expect(claims, isNotNull);
    expect(claims!.name, 'Syelly Nawilna Imroatush Sholikha');
    expect(claims.email, 'syelly@example.com');
    expect(claims.userId, '73A6A88BCB934BC18F5C95999D03E9E7');
  });

  test('falls back from userId to the standard sub claim', () {
    final claims = JwtClaims.parse(_token({'sub': 'subject-id'}));

    expect(claims?.userId, 'subject-id');
    expect(claims?.subject, 'subject-id');
  });

  test('accepts a payload with Base64 padding', () {
    final claims = JwtClaims.parse(
      _token({'name': 'Syelly Nawilna'}, padded: true),
    );

    expect(claims?.name, 'Syelly Nawilna');
  });

  test('treats blank claims as absent', () {
    final claims = JwtClaims.parse(_token({'name': '   ', 'email': ''}));

    expect(claims?.name, isNull);
    expect(claims?.email, isNull);
  });

  test('ignores malformed tokens', () {
    expect(JwtClaims.parse(null), isNull);
    expect(JwtClaims.parse(''), isNull);
    expect(JwtClaims.parse('not-a-token'), isNull);
    expect(JwtClaims.parse('header.payload.signature'), isNull);
    expect(
      JwtClaims.parse(
        '${_encode({'alg': 'HS256'})}.'
        '${_encode([1, 2, 3])}.'
        'signature',
      ),
      isNull,
    );
  });
}
