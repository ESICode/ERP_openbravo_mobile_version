import '../entities/employee_profile.dart';

/// Employee profile data for the signed-in account.
abstract interface class ProfileRepository {
  /// `GET /api/profile/me`.
  ///
  /// [fallback] supplies values for fields the endpoint does not return, such
  /// as the personal email, KTP address, emergency contact and work location.
  Future<EmployeeProfile> me({EmployeeProfile? fallback});
}
