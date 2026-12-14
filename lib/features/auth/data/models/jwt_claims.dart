import 'dart:convert';

/// The display claims carried by the login JWT.
///
/// The token is issued by the middleware and received directly from the login
/// endpoint. This parser only reads the payload for display identity; it does
/// not verify the signature and must never be used for authorization.
class JwtClaims {
  const JwtClaims(this._values);

  final Map<String, dynamic> _values;

  /// Decodes the payload segment, or returns `null` when [token] is not a
  /// three-part JWT with a JSON object payload.
  static JwtClaims? parse(String? token) {
    if (token == null || token.isEmpty) return null;

    final parts = token.split('.');
    if (parts.length != 3 || parts[1].isEmpty) return null;

    try {
      final payload = utf8.decode(
        base64Url.decode(base64Url.normalize(parts[1])),
      );
      final decoded = jsonDecode(payload);
      if (decoded is! Map<String, dynamic>) return null;
      return JwtClaims(decoded);
    } on FormatException {
      return null;
    } on ArgumentError {
      return null;
    }
  }

  String? get name => _string('name');

  String? get email => _string('email');

  /// The employee id claim, falling back to the standard `sub` claim.
  String? get userId => _string('userId') ?? subject;

  String? get subject => _string('sub');

  String? _string(String key) {
    final value = _values[key];
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
