import '../../config/api_facade.dart';

/// Announcement endpoints, rooted at the API host.
///
/// Example: `AnnouncementEndpoints.detail('42')` resolves to
/// `{API_BASE_URL}/api/announcements/42`.
abstract final class AnnouncementEndpoints {
  static const String _root = '/api/announcements';

  /// Active announcements published by HR.
  static String get list => ApiFacade.api(_root);

  static String detail(Object id) =>
      ApiFacade.api('$_root/${ApiFacade.segment(id)}');
}
