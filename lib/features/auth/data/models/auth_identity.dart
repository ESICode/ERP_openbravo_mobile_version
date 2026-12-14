import '../../domain/entities/auth_session.dart';
import 'jwt_claims.dart';

/// Returns the first non-blank value, trimmed.
String? firstNonEmpty(Iterable<String?> values) {
  for (final value in values) {
    final trimmed = value?.trim();
    if (trimmed != null && trimmed.isNotEmpty) return trimmed;
  }
  return null;
}

/// Overlays the JWT display claims on a session.
///
/// The token is the login endpoint's own statement of identity, so its `name`
/// wins over the login response's `name`; the response still covers fields the
/// token omits. Existing session values are kept when a claim is absent, which
/// makes this safe to use when refreshing a restored session.
AuthSession withJwtIdentity(AuthSession session, JwtClaims? claims) {
  if (claims == null) return session;

  return AuthSession(
    userId:
        firstNonEmpty([session.userId, claims.userId, claims.subject]) ?? '',
    username: session.username,
    displayName:
        firstNonEmpty([claims.name, session.displayName, session.username]) ??
        '',
    email: firstNonEmpty([claims.email, session.email]),
    organization: session.organization,
  );
}
