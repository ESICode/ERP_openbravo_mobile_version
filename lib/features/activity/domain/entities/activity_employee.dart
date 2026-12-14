/// Employee option returned by `/api/activity/assignees` and
/// `/api/activities/{id}/assignees`.
class ActivityEmployee {
  const ActivityEmployee({
    required this.id,
    required this.employeeNumber,
    required this.fullName,
    this.username = '',
    this.email = '',
  });

  final String id;
  final String employeeNumber;
  final String fullName;
  final String username;
  final String email;

  String get displayName {
    final name = fullName.trim();
    if (name.isNotEmpty) return name;
    final number = employeeNumber.trim();
    if (number.isNotEmpty) return number;
    final user = username.trim();
    if (user.isNotEmpty) return user;
    return email.trim();
  }

  String get subtitle {
    final number = employeeNumber.trim();
    if (number.isNotEmpty) return number;
    final user = username.trim();
    if (user.isNotEmpty) return user;
    return email.trim();
  }
}
