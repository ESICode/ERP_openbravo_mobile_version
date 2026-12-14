import '../entities/overtime_create_result.dart';
import '../entities/overtime_request.dart';

/// Reads and writes the signed-in employee's overtime requests.
abstract class OvertimeRepository {
  /// The employee's own requests, filtered by month and status on the server.
  Future<List<OvertimeRequest>> myRequests({
    DateTime? month,
    OvertimeStatus? status,
  });

  Future<OvertimeRequest> detail(String id);

  /// The approval chain of one request, ordered by step.
  Future<List<OvertimeApproval>> approvalHistory(String id);

  /// Uploads the picked files and returns the names the submit body expects.
  Future<List<String>> uploadAttachments(List<OvertimeAttachment> attachments);

  /// Submits a new request with the before-schedule and after-schedule
  /// durations. A section is only sent when its overtime is above zero; the
  /// API receives the work time plus its break as the schedule total.
  Future<OvertimeCreateResult> create({
    required DateTime date,
    required String title,
    required int afterDurationMinutes,
    required int afterBreakMinutes,
    required int beforeDurationMinutes,
    required int beforeBreakMinutes,
    String? reason,
    List<String> attachmentNames = const [],
  });
}
