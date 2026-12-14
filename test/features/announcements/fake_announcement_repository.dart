import 'package:hr_app/features/announcements/domain/entities/announcement.dart';
import 'package:hr_app/features/announcements/domain/repositories/announcement_repository.dart';

/// In-memory repository used by the announcement widget tests.
class FakeAnnouncementRepository implements AnnouncementRepository {
  FakeAnnouncementRepository({
    this.announcementsValue = const [],
    this.detailValue,
    this.listFailure,
    this.detailFailure,
  });

  final List<Announcement> announcementsValue;
  final Announcement? detailValue;
  final Object? listFailure;
  final Object? detailFailure;

  int listLoads = 0;
  int detailLoads = 0;
  String? lastDetailId;

  @override
  Future<List<Announcement>> announcements() async {
    listLoads++;
    final error = listFailure;
    if (error != null) throw error;
    return announcementsValue;
  }

  @override
  Future<Announcement> detail(String id) async {
    detailLoads++;
    lastDetailId = id;
    final error = detailFailure;
    if (error != null) throw error;
    final value = detailValue;
    if (value == null) throw StateError('no announcement detail');
    return value;
  }
}
