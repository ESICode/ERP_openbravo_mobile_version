import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/features/approval/data/models/approval_dto.dart';

Map<String, dynamic> _pendingOvertimeJson({String? title}) {
  return {
    'historyId': 'h-ot',
    'documentId': 'ot-1',
    'documentNo': 'OT-2612-2B3F1',
    'requesterName': 'Samuel Sibuea',
    'overtimeDate': '2026-12-10 00:00:00',
    'submittedAt': '2026-12-01 08:03:48',
    'reason': 'ajukan',
    'title': ?title,
    'duration': 60,
    'stepLevel': 1,
  };
}

void main() {
  test('parses the overtime title from the approval queue', () {
    final dto = PendingOvertimeApprovalDto.fromJson(
      _pendingOvertimeJson(title: 'pengerjaan mobil api'),
    );

    expect(dto.title, 'pengerjaan mobil api');
    expect(dto.reason, 'ajukan');
    expect(dto.toEntity().displayTitle, 'pengerjaan mobil api');
  });

  test('falls back to the reason when the queue row has no title', () {
    final dto = PendingOvertimeApprovalDto.fromJson(_pendingOvertimeJson());

    expect(dto.title, isEmpty);
    expect(dto.toEntity().displayTitle, 'ajukan');
  });
}
