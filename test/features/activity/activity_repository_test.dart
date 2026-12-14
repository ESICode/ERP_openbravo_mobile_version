import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/features/activity/data/datasources/activity_remote_datasource.dart';
import 'package:hr_app/features/activity/data/models/activity_dto.dart';
import 'package:hr_app/features/activity/data/repositories/activity_repository_impl.dart';
import 'package:hr_app/features/activity/domain/entities/activity.dart';

class _FakeRemote extends ActivityRemoteDataSource {
  _FakeRemote() : super(dio: Dio());

  ActivityDto? createRow;
  ActivityDto? assignRow;
  List<ActivityEmployeeDto> directory = const [];
  Object? assignError;
  List<String>? assignedIds;
  List<String>? createAssignedIds;
  int assignCalls = 0;

  @override
  Future<ActivityDto> create({
    required String title,
    required String description,
    required DateTime startDate,
    required DateTime targetDueDate,
    required ActivityPriority priority,
    List<String> assignedEmployeeIds = const [],
  }) async {
    createAssignedIds = assignedEmployeeIds;
    return createRow!;
  }

  @override
  Future<ActivityDto> assign(String activityId, List<String> userIds) async {
    assignCalls++;
    assignedIds = userIds;
    final error = assignError;
    if (error != null) throw error;
    return assignRow ?? createRow!;
  }

  @override
  Future<List<ActivityEmployeeDto>> searchAssignees() async => directory;
}

ActivityDto _row({
  String id = 'act-1',
  String? value,
  List<Map<String, dynamic>> assignees = const [],
}) {
  return ActivityDto.fromJson({
    'id': id,
    'value': value ?? id,
    'activityTitle': 'Audit stok gudang',
    'description': 'Periksa stok fisik',
    'status': 'IN_PROGRESS',
    'startDate': '2026-11-01 00:00:00',
    'targetDueDate': '2026-11-10 00:00:00',
    'assignees': assignees,
  });
}

Map<String, dynamic> _assignee(String id, String name) => {
  'adUserId': id,
  'fullName': name,
};

Future<Activity> _create(
  ActivityRepositoryImpl repository, {
  List<String> assignedEmployeeIds = const [],
}) {
  final now = DateTime.now();
  return repository.create(
    title: 'Audit stok gudang',
    description: 'Periksa stok fisik',
    startDate: now,
    targetDueDate: now.add(const Duration(days: 3)),
    priority: ActivityPriority.medium,
    assignedEmployeeIds: assignedEmployeeIds,
  );
}

void main() {
  test(
    'assigns selected employees the create response did not persist',
    () async {
      final remote = _FakeRemote()
        ..createRow = _row()
        ..assignRow = _row(assignees: [_assignee('emp-1', 'Budi Santoso')]);
      final repository = ActivityRepositoryImpl(remote: remote);

      final created = await _create(
        repository,
        assignedEmployeeIds: const ['emp-1'],
      );

      expect(remote.createAssignedIds, ['emp-1']);
      expect(remote.assignCalls, 1);
      expect(remote.assignedIds, ['emp-1']);
      expect(created.assignees.single.fullName, 'Budi Santoso');
    },
  );

  test(
    'does not call assign when create already returned the recipients',
    () async {
      final remote = _FakeRemote()
        ..createRow = _row(assignees: [_assignee('emp-1', 'Budi Santoso')]);
      final repository = ActivityRepositoryImpl(remote: remote);

      final created = await _create(
        repository,
        assignedEmployeeIds: const ['emp-1'],
      );

      expect(remote.assignCalls, 0);
      expect(created.assignees.single.id, 'emp-1');
    },
  );

  test('keeps the created activity when the follow-up assign fails', () async {
    final remote = _FakeRemote()
      ..createRow = _row()
      ..assignError = const FormatException('assign failed');
    final repository = ActivityRepositoryImpl(remote: remote);

    final created = await _create(
      repository,
      assignedEmployeeIds: const ['emp-1'],
    );

    expect(remote.assignCalls, 1);
    expect(created.id, 'act-1');
  });

  test('resolves assignee names from the directory by id', () async {
    final remote = _FakeRemote()
      ..directory = [
        ActivityEmployeeDto.fromJson(_assignee('emp-1', 'Budi Santoso')),
        ActivityEmployeeDto.fromJson(_assignee('emp-2', 'Sari Wulandari')),
      ];
    final repository = ActivityRepositoryImpl(remote: remote);

    final rows = await repository.assigneesByIds(['emp-2', 'missing', 'emp-1']);

    expect(rows.map((row) => row.fullName), ['Sari Wulandari', 'Budi Santoso']);
  });
}
