import '../../domain/entities/announcement.dart';
import '../../domain/repositories/announcement_repository.dart';
import '../datasources/announcement_remote_datasource.dart';

class AnnouncementRepositoryImpl implements AnnouncementRepository {
  AnnouncementRepositoryImpl({required AnnouncementRemoteDataSource remote})
    : _remote = remote;

  final AnnouncementRemoteDataSource _remote;

  @override
  Future<List<Announcement>> announcements() async {
    final rows = await _remote.announcements();
    return rows.map((row) => row.toEntity()).toList(growable: false);
  }

  @override
  Future<Announcement> detail(String id) async {
    final row = await _remote.detail(id);
    return row.toEntity();
  }
}
