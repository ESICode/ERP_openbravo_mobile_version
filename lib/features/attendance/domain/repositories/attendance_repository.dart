import '../../domain/entities/attendance_clock.dart';
import '../../domain/entities/attendance_record.dart';
import '../../domain/entities/attendance_today.dart';

/// Manual-attendance data for the signed-in employee.
abstract interface class AttendanceRepository {
  /// Requests for [month] (year and month), optionally filtered by [status].
  Future<List<AttendanceRecord>> myRequests({
    DateTime? month,
    AttendanceStatus? status,
  });

  /// Today's clock-in/out record, or null before the employee clocks in.
  Future<AttendanceToday?> today();

  /// Uploads the picked attachments and returns the server file names.
  Future<List<String>> uploadAttachments(
    List<AttendanceAttachment> attachments,
  );

  /// Records a dashboard clock-in/out with its supporting selfie.
  Future<AttendanceClockResult> clock({
    required AttendanceClockType type,
    required String lokasi,
    required DateTime timestamp,
    String catatan = '',
    String attachmentName = '',
  });

  /// Submits a new request and returns the created row plus the API message.
  Future<AttendanceCreateResult> create({
    DateTime? jamMasuk,
    DateTime? jamKeluar,
    required String reason,
    String catatanMasuk = '',
    String catatanKeluar = '',
    List<String> attachmentNames = const [],
  });

  /// Approval chain of one request, ordered by `stepLevel`.
  Future<List<AttendanceApprovalStep>> approvalHistory(String id);
}
