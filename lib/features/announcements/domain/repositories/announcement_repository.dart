import '../entities/announcement.dart';

/// HR announcements for the signed-in employee.
abstract interface class AnnouncementRepository {
  /// Active announcements from `GET /api/announcements`.
  Future<List<Announcement>> announcements();

  /// One announcement from `GET /api/announcements/{id}`.
  Future<Announcement> detail(String id);
}
