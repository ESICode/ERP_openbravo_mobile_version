import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/features/activity/data/models/activity_dto.dart';
import 'package:hr_app/features/activity/data/models/activity_task_dto.dart';
import 'package:hr_app/features/activity/domain/entities/activity.dart';
import 'package:hr_app/features/activity/domain/entities/activity_task.dart';

void main() {
  test('parses the /api/activity/my response shape', () {
    final dto = ActivityDto.fromJson({
      'id': 'act-1',
      'value': 'ACT-2026-0001',
      'activityTitle': 'Audit stok gudang',
      'description': 'Periksa stok fisik',
      'status': 'IN_PROGRESS',
      'adUserId': 'user-1',
      'creatorName': 'Jovi',
      'startDate': '2026-11-10 00:00:00',
      'targetDueDate': '2026-11-20 00:00:00',
      'priority': 'URGENT',
      'creator': true,
      'assignees': [
        {'adUserId': 'emp-1', 'fullName': 'Budi Santoso'},
        {'adUserId': 'emp-2', 'fullName': 'Sari Wulandari'},
      ],
      'tasks': [
        {'id': 't1', 'status': 'COMPLETED'},
        {'id': 't2', 'status': 'IN_PROGRESS'},
        {'id': 't3', 'status': 'COMPLETED'},
      ],
    });

    expect(dto.id, 'act-1');
    expect(dto.documentNumber, 'ACT-2026-0001');
    expect(dto.toEntity().displayId, 'ACT-2026-0001');
    expect(dto.title, 'Audit stok gudang');
    expect(dto.picId, 'user-1');
    expect(dto.picName, 'Jovi');
    expect(dto.priority, ActivityPriority.high);
    expect(dto.isCreator, isTrue);
    expect(dto.assignedEmployeeIds, ['emp-1', 'emp-2']);
    expect(dto.assignees, hasLength(2));
    expect(dto.assignees.first.fullName, 'Budi Santoso');
    expect(dto.tasks, hasLength(3));
    expect(dto.tasks.first.status, ActivityTaskStatus.completed);
    expect(dto.totalTasks, 3);
    expect(dto.completedTasks, 2);
  });

  test('parses one task row from /api/activity/{id}/tasks', () {
    final dto = ActivityTaskDto.fromJson({
      'id': 'TASK-2026-0001',
      'swapActivityId': 'a1',
      'adUserId': 'emp-1',
      'creatorName': 'Jovi',
      'taskTitle': 'Membuat halaman UI Absensi',
      'description': 'Integrasi endpoint clock in/out',
      'status': 'COMPLETED',
      'plannedDueDate': '2026-11-28T17:00:00.000Z',
      'actualCompletedDate': '2026-11-29T09:00:00.000Z',
      'attachments': 'mockup.png, brief.pdf',
      'attachmentUrls': ['http://host/api/files/att_1.png'],
      'cancellationReason': '',
      'created': '2026-11-25T08:00:00.000Z',
      'updated': '2026-11-29T09:00:00.000Z',
    });

    final task = dto.toEntity();

    expect(task.id, 'TASK-2026-0001');
    expect(task.title, 'Membuat halaman UI Absensi');
    expect(task.status, ActivityTaskStatus.completed);
    expect(task.isCompleted, isTrue);
    expect(task.canChangeStatus, isFalse);
    expect(task.created, isNotNull);
    expect(task.plannedDueDate, isNotNull);
    expect(task.actualCompletedDate, isNotNull);
    expect(
      task.attachmentNames,
      containsAll(<String>['mockup.png', 'brief.pdf', 'att_1.png']),
    );
  });

  test('keeps explicit task totals when the backend reports them', () {
    final dto = ActivityDto.fromJson({
      'id': 'act-2',
      'activityTitle': 'Rapat bulanan',
      'startDate': '2026-11-01 00:00:00',
      'targetDueDate': '2026-11-05 00:00:00',
      'totalTasks': 8,
      'completedTasks': 6,
      'tasks': [
        {'id': 't1', 'status': 'COMPLETED'},
      ],
    });

    expect(dto.totalTasks, 8);
    expect(dto.completedTasks, 6);
  });

  test('parses the /api/activity/assignees response shape', () {
    final dto = ActivityEmployeeDto.fromJson({
      'adUserId': 'emp-1',
      'fullName': 'Budi Santoso',
      'username': 'budi',
      'email': 'budi@example.com',
    });

    expect(dto.id, 'emp-1');
    expect(dto.fullName, 'Budi Santoso');
    expect(dto.username, 'budi');
    expect(dto.email, 'budi@example.com');

    final employee = dto.toEntity();
    expect(employee.displayName, 'Budi Santoso');
    // No employee number, so the username is the subtitle.
    expect(employee.subtitle, 'budi');
  });

  test('still parses the older activity shape', () {
    final dto = ActivityDto.fromJson({
      'activityId': 'act-3',
      'activityTitle': 'Laporan mingguan',
      'status': 'COMPLETED',
      'priority': 'LOW',
      'startDate': '2026-10-01 00:00:00',
      'targetDueDate': '2026-10-07 00:00:00',
      'picId': 'user-2',
      'picName': 'Sari Wulandari',
      'assignedEmployees': [
        {'id': 'emp-3', 'fullName': 'Budi Santoso'},
      ],
      'taskProgress': '4/5',
    });

    expect(dto.id, 'act-3');
    expect(dto.picName, 'Sari Wulandari');
    expect(dto.priority, ActivityPriority.low);
    expect(dto.assignedEmployeeIds, ['emp-3']);
    expect(dto.assignees.single.fullName, 'Budi Santoso');
    // Older responses have no `value`; the raw id remains the display id.
    expect(dto.toEntity().displayId, 'act-3');
    expect(dto.totalTasks, 5);
    expect(dto.completedTasks, 4);
  });
}
