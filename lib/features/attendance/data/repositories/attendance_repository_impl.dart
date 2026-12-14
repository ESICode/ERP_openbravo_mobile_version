import '../../domain/entities/attendance_clock.dart';
import '../../domain/entities/attendance_record.dart';
import '../../domain/entities/attendance_today.dart';
import '../../domain/repositories/attendance_repository.dart';
import '../datasources/attendance_remote_datasource.dart';

class AttendanceRepositoryImpl implements AttendanceRepository {
  AttendanceRepositoryImpl({required AttendanceRemoteDataSource remote})
    : _remote = remote;

  final AttendanceRemoteDataSource _remote;

  @override
  Future<List<AttendanceRecord>> myRequests({
    DateTime? month,
    AttendanceStatus? status,
  }) async {
    final rows = await _remote.myRequests(month: month, status: status);
    return rows.map((row) => row.toEntity()).toList(growable: false);
  }

  @override
  Future<AttendanceToday?> today() async {
    final row = await _remote.today();
    return row?.toEntity();
  }

  @override
  Future<List<String>> uploadAttachments(
    List<AttendanceAttachment> attachments,
  ) {
    return _remote.uploadAttachments(attachments);
  }

  @override
  Future<AttendanceClockResult> clock({
    required AttendanceClockType type,
    required String lokasi,
    required DateTime timestamp,
    String catatan = '',
    String attachmentName = '',
  }) {
    return _remote.clock(
      type: type,
      lokasi: lokasi,
      timestamp: timestamp,
      catatan: catatan,
      attachmentName: attachmentName,
    );
  }

  @override
  Future<AttendanceCreateResult> create({
    DateTime? jamMasuk,
    DateTime? jamKeluar,
    required String reason,
    String catatanMasuk = '',
    String catatanKeluar = '',
    List<String> attachmentNames = const [],
  }) {
    return _remote.create(
      jamMasuk: jamMasuk,
      jamKeluar: jamKeluar,
      reason: reason,
      catatanMasuk: catatanMasuk,
      catatanKeluar: catatanKeluar,
      attachmentNames: attachmentNames,
    );
  }

  @override
  Future<List<AttendanceApprovalStep>> approvalHistory(String id) async {
    final rows = await _remote.approvalHistory(id);
    final steps = rows.map((row) => row.toEntity()).toList()
      ..sort((a, b) => a.stepLevel.compareTo(b.stepLevel));
    return List.unmodifiable(steps);
  }
}
