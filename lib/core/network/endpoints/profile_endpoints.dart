import '../../config/api_facade.dart';

/// Employee-profile endpoints, rooted at the API host.
abstract final class ProfileEndpoints {
  /// The signed-in employee's complete profile record.
  static String get me => ApiFacade.api('/api/profile/me');
}
