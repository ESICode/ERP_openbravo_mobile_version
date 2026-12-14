import 'package:hr_app/features/overtime/domain/entities/overtime_create_result.dart';
import 'package:hr_app/features/overtime/domain/entities/overtime_request.dart';
import 'package:hr_app/features/overtime/domain/repositories/overtime_repository.dart';

/// In-memory repository used by the overtime widget tests.
class FakeOvertimeRepository implements OvertimeRepository {
  FakeOvertimeRepository({
    this.requests = const [],
    this.detailValue,
    this.approvals = const [],
    this.createValue,
    this.createMessage = '',
    this.failure,
    this.createFailure,
    this.uploadedNames = const ['att_uploaded.pdf'],
  });

  final List<OvertimeRequest> requests;
  final OvertimeRequest? detailValue;
  final List<OvertimeApproval> approvals;
  final OvertimeRequest? createValue;

  /// Backend message returned with the created request.
  final String createMessage;
  final Object? failure;
  final Object? createFailure;
  final List<String> uploadedNames;

  DateTime? lastMonth;
  OvertimeStatus? lastStatus;
  int myRequestLoads = 0;
  String? lastDetailId;
  DateTime? lastDate;
  String? lastTitle;
  int? lastAfterDurationMinutes;
  int? lastAfterBreakMinutes;
  int? lastBeforeDurationMinutes;
  int? lastBeforeBreakMinutes;
  String? lastReason;
  List<String>? lastAttachmentNames;
  int createCalls = 0;

  void _maybeFail() {
    final error = failure;
    if (error != null) throw error;
  }

  @override
  Future<List<OvertimeRequest>> myRequests({
    DateTime? month,
    OvertimeStatus? status,
  }) async {
    lastMonth = month;
    lastStatus = status;
    myRequestLoads++;
    _maybeFail();
    return requests;
  }

  @override
  Future<OvertimeRequest> detail(String id) async {
    lastDetailId = id;
    _maybeFail();
    final value = detailValue;
    if (value != null) return value;
    for (final request in requests) {
      if (request.id == id) return request;
    }
    throw StateError('no detail for $id');
  }

  @override
  Future<List<OvertimeApproval>> approvalHistory(String id) async {
    _maybeFail();
    return approvals;
  }

  @override
  Future<List<String>> uploadAttachments(
    List<OvertimeAttachment> attachments,
  ) async {
    _maybeFail();
    return uploadedNames;
  }

  @override
  Future<OvertimeCreateResult> create({
    required DateTime date,
    required String title,
    required int afterDurationMinutes,
    required int afterBreakMinutes,
    required int beforeDurationMinutes,
    required int beforeBreakMinutes,
    String? reason,
    List<String> attachmentNames = const [],
  }) async {
    createCalls++;
    lastDate = date;
    lastTitle = title;
    lastAfterDurationMinutes = afterDurationMinutes;
    lastAfterBreakMinutes = afterBreakMinutes;
    lastBeforeDurationMinutes = beforeDurationMinutes;
    lastBeforeBreakMinutes = beforeBreakMinutes;
    lastReason = reason;
    lastAttachmentNames = attachmentNames;
    final error = createFailure;
    if (error != null) throw error;

    return OvertimeCreateResult(
      request:
          createValue ??
          OvertimeRequest(
            id: 'overtime-new',
            status: OvertimeStatus.pending,
            date: date,
            title: title,
            duration: Duration(
              minutes: afterDurationMinutes + beforeDurationMinutes,
            ),
            breakDuration: Duration(
              minutes: afterBreakMinutes + beforeBreakMinutes,
            ),
            reason: reason ?? '',
            submittedAt: DateTime.now(),
            attachments: const [],
          ),
      message: createMessage,
    );
  }
}
