import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/features/announcements/data/models/announcement_dto.dart';

void main() {
  test('parses an announcement list row', () {
    final dto = AnnouncementDto.fromJson({
      'id': 'ann-1',
      'organizationName': 'PT Contoh Sejahtera',
      'active': true,
      'categoryTitle': 'Kebijakan',
      'title': 'Perubahan jam kerja',
      'description': 'Jam kerja berubah mulai 1 Desember.',
      'startDate': '2026-11-25 00:00:00',
      'endDate': '2026-12-05 00:00:00',
      'createdAt': '2026-11-20T09:30:00.000Z',
      'createdBy': 'HRD',
    });

    final announcement = dto.toEntity();

    expect(announcement.id, 'ann-1');
    expect(announcement.organizationName, 'PT Contoh Sejahtera');
    expect(announcement.categoryTitle, 'Kebijakan');
    expect(announcement.title, 'Perubahan jam kerja');
    expect(announcement.active, isTrue);
    expect(announcement.startDate, isNotNull);
    expect(announcement.endDate, isNotNull);
    expect(announcement.createdAt, isNotNull);
    expect(announcement.createdBy, 'HRD');
  });

  test('parses string booleans and missing optional dates', () {
    final dto = AnnouncementDto.fromJson({
      'id': 'ann-2',
      'title': 'Pengumuman singkat',
      'description': '',
      'active': 'true',
    });

    final announcement = dto.toEntity();

    expect(announcement.active, isTrue);
    expect(announcement.startDate, isNull);
    expect(announcement.endDate, isNull);
    expect(announcement.createdAt, isNull);
    expect(announcement.categoryTitle, isEmpty);
    expect(announcement.organizationName, isEmpty);
  });

  test('treats an unknown active value as inactive', () {
    final dto = AnnouncementDto.fromJson({
      'id': 'ann-3',
      'title': 'Pengumuman lama',
      'active': 'N',
    });

    expect(dto.toEntity().active, isFalse);
  });
}
