/// The signed-in identity.
///
/// Domain entity: plain Dart, no JSON, no Flutter, no storage concerns.
class AuthSession {
  const AuthSession({
    required this.userId,
    required this.username,
    required this.displayName,
    this.email,
    this.organization,
  });

  final String userId;
  final String username;
  final String displayName;

  /// Email from the login response, when the backend provides one.
  final String? email;

  final String? organization;

  String get initials {
    final parts = displayName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}
