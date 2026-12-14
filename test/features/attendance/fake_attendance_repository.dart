import 'package:hr_app/features/attendance/domain/entities/attendance_clock.dart';
import 'package:hr_app/features/attendance/domain/entities/attendance_record.dart';
import 'package:hr_app/features/attendance/domain/entities/attendance_today.dart';
import 'package:hr_app/features/attendance/domain/repositories/attendance_repository.dart';

/// In-memory repository used by the manual-attendance widget tests.
class FakeAttendanceRepository implements AttendanceRepository {
  FakeAttendanceRepository({
    this.records = const [],
    this.listFailure,
    this.createResult,
    this.createFailure,
    this.history = const {},
    this.historyFailure,
    this.clockResult,
    this.clockFailure,
    this.todayResult,
    this.todayFailure,
  });

  final List<AttendanceRecord> records;
  final Object? listFailure;
  final AttendanceCreateResult? createResult;
  final Object? createFailure;
  final Map<String, List<AttendanceApprovalStep>> history;
  final Object? historyFailure;
  final AttendanceClockResult? clockResult;
  final Object? clockFailure;
  final AttendanceToday? todayResult;
  final Object? todayFailure;

  int listLoads = 0;
  DateTime? lastMonth;
  AttendanceStatus? lastStatus;
  int historyLoads = 0;
  final List<String> historyIds = [];
  int createCalls = 0;
  DateTime? lastJamMasuk;
  DateTime? lastJamKeluar;
  String? lastReason;
  String? lastCatatanMasuk;
  String? lastCatatanKeluar;
  List<String> lastAttachmentNames = const [];
  int uploadCalls = 0;
  List<AttendanceAttachment> lastUploadedAttachments = const [];
  int clockCalls = 0;
  int todayLoads = 0;
  AttendanceClockType? lastClockType;
  String? lastLokasi;
  DateTime? lastClockTimestamp;
  String? lastClockCatatan;
  String? lastClockAttachment;

  @override
  Future<List<String>> uploadAttachments(
    List<AttendanceAttachment> attachments,
  ) async {
    uploadCalls++;
    lastUploadedAttachments = attachments;
    return [for (final attachment in attachments) attachment.name];
  }

  @override
  Future<AttendanceClockResult> clock({
    required AttendanceClockType type,
    required String lokasi,
    required DateTime timestamp,
    String catatan = '',
    String attachmentName = '',
  }) async {
    clockCalls++;
    lastClockType = type;
    lastLokasi = lokasi;
    lastClockTimestamp = timestamp;
    lastClockCatatan = catatan;
    lastClockAttachment = attachmentName;
    final error = clockFailure;
    if (error != null) throw error;
    return clockResult ??
        AttendanceClockResult(
          message: 'Presensi berhasil dikirim.',
          type: type,
        );
  }

  @override
  Future<AttendanceToday?> today() async {
    todayLoads++;
    final error = todayFailure;
    if (error != null) throw error;
    return todayResult;
  }

  @override
  Future<List<AttendanceRecord>> myRequests({
    DateTime? month,
    AttendanceStatus? status,
  }) async {
    listLoads++;
    lastMonth = month;
    lastStatus = status;
    final error = listFailure;
    if (error != null) throw error;
    return records;
  }

  @override
  Future<AttendanceCreateResult> create({
    DateTime? jamMasuk,
    DateTime? jamKeluar,
    required String reason,
    String catatanMasuk = '',
    String catatanKeluar = '',
    List<String> attachmentNames = const [],
  }) async {
    createCalls++;
    lastJamMasuk = jamMasuk;
    lastJamKeluar = jamKeluar;
    lastReason = reason;
    lastCatatanMasuk = catatanMasuk;
    lastCatatanKeluar = catatanKeluar;
    lastAttachmentNames = attachmentNames;
    final error = createFailure;
    if (error != null) throw error;
    final value = createResult;
    if (value == null) throw StateError('no create result');
    return value;
  }

  @override
  Future<List<AttendanceApprovalStep>> approvalHistory(String id) async {
    historyLoads++;
    historyIds.add(id);
    final error = historyFailure;
    if (error != null) throw error;
    return history[id] ?? const [];
  }
}
