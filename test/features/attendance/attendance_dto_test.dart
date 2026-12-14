import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/features/attendance/data/models/attendance_dto.dart';
import 'package:hr_app/features/attendance/domain/entities/attendance_record.dart';

void main() {
  test('parses a manual-attendance list row', () {
    final row = AttendanceDto.fromJson({
      'id': 'att-1',
      'adUserId': '1',
      'value': 'AM-2026-0001',
      'reason': 'Kendala mesin / aplikasi',
      'catatanMasuk': 'Kendala mesin / aplikasi',
      'catatanKeluar': 'Lupa presensi pulang',
      'jamMasuk': '2026-11-16 08:00:00',
      'jamKeluar': '2026-11-16 17:00:00',
      'status': 'WA',
      'statusLabel': 'Menunggu Persetujuan',
      'created': '2026-11-16 09:30:00',
    }).toEntity();

    expect(row.id, 'att-1');
    expect(row.ownerId, '1');
    expect(row.documentNo, 'AM-2026-0001');
    expect(row.reason, 'Kendala mesin / aplikasi');
    expect(row.catatanMasuk, 'Kendala mesin / aplikasi');
    expect(row.catatanKeluar, 'Lupa presensi pulang');
    expect(row.jamMasuk, DateTime(2026, 11, 16, 8));
    expect(row.jamKeluar, DateTime(2026, 11, 16, 17));
    expect(row.status, AttendanceStatus.pending);
    expect(row.displayReason, 'Kendala mesin / aplikasi');
  });

  test('maps the API status codes', () {
    AttendanceStatus status(String value) =>
        AttendanceDto.fromJson({'status': value}).toEntity().status;

    expect(status('AP'), AttendanceStatus.approved);
    expect(status('REJECTED'), AttendanceStatus.rejected);
    expect(status('RJ'), AttendanceStatus.rejected);
    expect(status('WA'), AttendanceStatus.pending);
    expect(status('unknown'), AttendanceStatus.pending);
  });

  test('falls back to jamMasuk when created is absent', () {
    final row = AttendanceDto.fromJson({
      'id': 'att-2',
      'jamMasuk': '2026-11-17 08:15:00',
    }).toEntity();

    expect(row.created, DateTime(2026, 11, 17, 8, 15));
    expect(row.date, DateTime(2026, 11, 17, 8, 15));
    expect(row.displayReason, isEmpty);
  });

  test('parses approval steps and drops automatic notes', () {
    final approved = AttendanceApprovalStepDto.fromJson({
      'id': 'h1',
      'stepLevel': 1,
      'action': 'AP',
      'notes': 'Disetujui oleh Sambal Mitra',
      'actionAt': '2026-11-18 10:00:00',
    }).toEntity();
    final rejected = AttendanceApprovalStepDto.fromJson({
      'id': 'h2',
      'stepLevel': 2,
      'action': 'RJ',
      'notes': 'Bukti belum sesuai. Silakan ajukan kembali.',
      'actionAt': '2026-11-18 11:00:00',
    }).toEntity();
    final pending = AttendanceApprovalStepDto.fromJson({
      'id': 'h3',
      'stepLevel': 3,
      'action': 'WA',
      'notes': 'Menunggu persetujuan HR',
    }).toEntity();

    expect(approved.isApproved, isTrue);
    expect(approved.decisionNote, isNull);
    expect(rejected.isRejected, isTrue);
    expect(
      rejected.decisionNote,
      'Bukti belum sesuai. Silakan ajukan kembali.',
    );
    expect(pending.isApproved, isFalse);
    expect(pending.actionAt, isNull);
  });

  test('treats a 00:00 clock as not filled', () {
    expect(attendanceClockIsSet(null), isFalse);
    expect(attendanceClockIsSet(DateTime(2026, 11, 16)), isFalse);
    expect(attendanceClockIsSet(DateTime(2026, 11, 16, 0, 1)), isTrue);
    expect(attendanceClockIsSet(DateTime(2026, 11, 16, 8)), isTrue);
  });

  test('builds attachments from attachmentUrls', () {
    final row = AttendanceDto.fromJson({
      'id': 'att-3',
      'attachmentUrls': [
        'http://api.test/api/files/foto_satu.jpg',
        'http://api.test/api/files/foto_dua.png',
      ],
    }).toEntity();

    expect(row.attachments, hasLength(2));
    expect(row.attachments.first.name, 'foto_satu.jpg');
    expect(row.attachments.first.mimeType, 'image/jpeg');
    expect(
      row.attachments.first.url,
      'http://api.test/api/files/foto_satu.jpg',
    );
    expect(row.attachments.last.name, 'foto_dua.png');
    expect(row.attachments.last.mimeType, 'image/png');
  });

  test('accepts the attachmentURLs spelling', () {
    final row = AttendanceDto.fromJson({
      'id': 'att-4',
      'attachmentURLs': ['http://api.test/api/files/surat.pdf'],
    }).toEntity();

    expect(row.attachments.single.name, 'surat.pdf');
    expect(row.attachments.single.isPdf, isTrue);
  });

  test('falls back to the comma separated attachments field', () {
    final row = AttendanceDto.fromJson({
      'id': 'att-5',
      'attachments': 'foto_satu.jpg, foto_dua.jpeg',
    }).toEntity();

    expect(row.attachments.map((item) => item.name), [
      'foto_satu.jpg',
      'foto_dua.jpeg',
    ]);
    expect(row.attachments.first.url, contains('/api/files/'));
    expect(row.attachments.last.mimeType, 'image/jpeg');
  });

  test('prefers attachmentUrls over the attachments field', () {
    final row = AttendanceDto.fromJson({
      'id': 'att-6',
      'attachments': 'lama.jpg',
      'attachmentUrls': ['http://api.test/api/files/baru.jpg'],
    }).toEntity();

    expect(row.attachments.single.name, 'baru.jpg');
  });
}
