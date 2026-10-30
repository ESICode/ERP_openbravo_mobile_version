import '../../../../core/network/json_envelope.dart';
import '../../domain/entities/auth_session.dart';

/// Wire representation of an `ADUser` row.
///
/// Kept separate from [AuthSession] so a server schema change never reaches the
/// domain layer.
class AppUserDto {
  const AppUserDto({
    required this.id,
    required this.username,
    required this.name,
    this.organization,
    this.isActive = true,
  });

  final String id;
  final String username;
  final String name;
  final String? organization;
  final bool isActive;

  factory AppUserDto.fromJson(Map<String, dynamic> json) {
    final id = stringField(json, 'id') ?? '';
    final username = stringField(json, 'username') ?? '';
    return AppUserDto(
      id: id,
      username: username,
      name:
          stringField(json, 'name') ??
          stringField(json, '_identifier') ??
          username,
      organization:
          stringField(json, 'organization') ??
          stringField(json, 'organization\$_identifier'),
      isActive: boolField(json, 'active', fallback: true),
    );
  }

  AuthSession toSession() => AuthSession(
    userId: id,
    username: username,
    displayName: name,
    organization: organization,
  );
}
