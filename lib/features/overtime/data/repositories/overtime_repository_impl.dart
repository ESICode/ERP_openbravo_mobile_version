import '../../domain/entities/overtime_create_result.dart';
import '../../domain/entities/overtime_request.dart';
import '../../domain/repositories/overtime_repository.dart';
import '../datasources/overtime_remote_datasource.dart';

class OvertimeRepositoryImpl implements OvertimeRepository {
  OvertimeRepositoryImpl({required OvertimeRemoteDataSource remote})
    : _remote = remote;

  final OvertimeRemoteDataSource _remote;

  @override
  Future<List<OvertimeRequest>> myRequests({
    DateTime? month,
    OvertimeStatus? status,
  }) async {
    final rows = await _remote.myRequests(
      month: month,
      status: _codeFor(status),
    );
    return rows.map((row) => row.toEntity()).toList(growable: false);
  }

  @override
  Future<OvertimeRequest> detail(String id) async {
    final row = await _remote.detail(id);
    return row.toEntity();
  }

  @override
  Future<List<OvertimeApproval>> approvalHistory(String id) async {
    final rows = await _remote.approvalHistory(id);
    final steps = rows.map((row) => row.toEntity()).toList()
      ..sort((a, b) => a.stepLevel.compareTo(b.stepLevel));
    return List.unmodifiable(steps);
  }

  @override
  Future<List<String>> uploadAttachments(List<OvertimeAttachment> attachments) {
    return _remote.uploadAttachments(attachments);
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
    return _remote.create(
      date: date,
      title: title,
      afterDurationMinutes: afterDurationMinutes,
      afterBreakMinutes: afterBreakMinutes,
      beforeDurationMinutes: beforeDurationMinutes,
      beforeBreakMinutes: beforeBreakMinutes,
      reason: reason,
      attachmentNames: attachmentNames,
    );
  }

  static OvertimeStatusFilterCode? _codeFor(OvertimeStatus? status) {
    return switch (status) {
      null => null,
      OvertimeStatus.approved => OvertimeStatusFilterCode.approved,
      OvertimeStatus.rejected => OvertimeStatusFilterCode.rejected,
      OvertimeStatus.pending => OvertimeStatusFilterCode.waiting,
      // Cancelled steps never reach `/my`, which filters whole documents.
      OvertimeStatus.cancelled => null,
    };
  }
}
