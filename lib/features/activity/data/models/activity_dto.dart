import '../../../../core/network/api_date.dart';
import '../../domain/entities/activity.dart';
import '../../domain/entities/activity_employee.dart';
import '../../domain/entities/activity_task.dart';
import 'activity_task_dto.dart';

String? _string(Object? value) {
  if (value is String) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
  return null;
}

int _int(Object? value) {
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value.trim()) ?? 0;
  return 0;
}

bool _bool(Object? value) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) return value.trim().toLowerCase() == 'true';
  return false;
}

List<String> _employeeIds(Object? value) {
  if (value is! List) return const [];
  final ids = <String>[];
  for (final item in value) {
    if (item is String && item.trim().isNotEmpty) {
      ids.add(item.trim());
    } else if (item is Map) {
      final id =
          _string(item['id']) ??
          _string(item['employeeId']) ??
          _string(item['adUserId']);
      if (id != null) ids.add(id);
    }
  }
  return List.unmodifiable(ids);
}

ActivityStatus activityStatusFrom(Object? value) {
  switch (_string(value)?.toUpperCase()) {
    case 'COMPLETED':
      return ActivityStatus.completed;
    case 'CANCELLED':
      return ActivityStatus.cancelled;
    default:
      return ActivityStatus.inProgress;
  }
}

ActivityPriority activityPriorityFrom(Object? value) {
  switch (_string(value)?.toUpperCase()) {
    case 'HIGH':
    case 'URGENT':
      return ActivityPriority.high;
    case 'LOW':
      return ActivityPriority.low;
    default:
      return ActivityPriority.medium;
  }
}

/// One activity row (`/api/activity/my`, `/api/activity/{id}`).
class ActivityDto {
  const ActivityDto({
    required this.id,
    required this.title,
    required this.description,
    required this.status,
    required this.priority,
    required this.startDate,
    required this.targetDueDate,
    required this.assignedEmployeeIds,
    required this.assignees,
    required this.tasks,
    required this.totalTasks,
    required this.completedTasks,
    this.documentNumber = '',
    this.picId = '',
    this.picName = '',
    this.actualCompletedDate,
    this.created,
    this.isCreator = false,
  });

  final String id;
  final String title;
  final String description;
  final ActivityStatus status;
  final ActivityPriority priority;
  final DateTime startDate;
  final DateTime targetDueDate;
  final DateTime? actualCompletedDate;
  final DateTime? created;
  final String picId;
  final String picName;
  final List<String> assignedEmployeeIds;
  final List<ActivityEmployeeDto> assignees;
  final List<ActivityTaskDto> tasks;
  final int totalTasks;
  final int completedTasks;

  /// Human-readable document number from the `value` field. The `id` field
  /// stays the API key used by detail/task/assign endpoints.
  final String documentNumber;
  final bool isCreator;

  factory ActivityDto.fromJson(Map<String, dynamic> json) {
    final start = parseApiDate(json['startDate']) ?? DateTime.now();
    final target =
        parseApiDate(json['targetDueDate']) ??
        parseApiDate(json['targetDate']) ??
        start;

    // `/api/activity/{id}` nests full assignee objects under `assignees`;
    // older responses list them under `assignedEmployees` as ids or objects.
    final assigneeRows = <ActivityEmployeeDto>[];
    void addAssignee(ActivityEmployeeDto employee) {
      if (employee.id.isEmpty) return;
      if (assigneeRows.any((row) => row.id == employee.id)) return;
      assigneeRows.add(employee);
    }

    final rawAssignees = json['assignees'];
    if (rawAssignees is List) {
      for (final item in rawAssignees) {
        if (item is Map) {
          addAssignee(
            ActivityEmployeeDto.fromJson(item.cast<String, dynamic>()),
          );
        }
      }
    }
    final rawAssigned = json['assignedEmployees'];
    if (rawAssigned is List) {
      for (final item in rawAssigned) {
        if (item is Map) {
          addAssignee(
            ActivityEmployeeDto.fromJson(item.cast<String, dynamic>()),
          );
        }
      }
    }

    final taskRows = <ActivityTaskDto>[];
    final rawTasks = json['tasks'];
    if (rawTasks is List) {
      for (final item in rawTasks) {
        if (item is Map) {
          taskRows.add(ActivityTaskDto.fromJson(item.cast<String, dynamic>()));
        }
      }
    }

    // Older rows expose task progress only as the `completed/total` string,
    // while `/api/activity/my` nests the tasks themselves.
    var total = _int(json['totalTasks']);
    var completed = _int(json['completedTasks']);
    if (total == 0 && taskRows.isNotEmpty) {
      total = taskRows.length;
      completed = taskRows
          .where((task) => task.status == ActivityTaskStatus.completed)
          .length;
    }
    if (total == 0) {
      final progress = _string(json['taskProgress']);
      final parts = progress?.split('/');
      if (parts != null && parts.length == 2) {
        completed = int.tryParse(parts[0].trim()) ?? completed;
        total = int.tryParse(parts[1].trim()) ?? total;
      }
    }

    // `/api/activity/my` names the PIC `creatorName` and nests the assigned
    // employees under `assignees`.
    final assigned = _employeeIds(json['assignedEmployees']);
    final assignedIds = assigned.isNotEmpty
        ? assigned
        : (assigneeRows.isNotEmpty
              ? assigneeRows.map((employee) => employee.id).toList()
              : _employeeIds(json['assignees']));

    return ActivityDto(
      id: _string(json['activityId']) ?? _string(json['id']) ?? '',
      title: _string(json['activityTitle']) ?? _string(json['title']) ?? '',
      description: _string(json['description']) ?? '',
      status: activityStatusFrom(json['status']),
      priority: activityPriorityFrom(json['priority']),
      startDate: start,
      targetDueDate: target,
      actualCompletedDate: parseApiDate(json['actualCompletedDate']),
      created: parseApiDate(json['created']),
      picId: _string(json['picId']) ?? _string(json['adUserId']) ?? '',
      picName: _string(json['picName']) ?? _string(json['creatorName']) ?? '',
      assignedEmployeeIds: assignedIds,
      assignees: assigneeRows,
      tasks: taskRows,
      totalTasks: total,
      completedTasks: completed,
      documentNumber: _string(json['value']) ?? '',
      isCreator: _bool(json['creator']),
    );
  }

  Activity toEntity() {
    return Activity(
      id: id,
      title: title,
      description: description,
      status: status,
      priority: priority,
      startDate: startDate,
      targetDueDate: targetDueDate,
      actualCompletedDate: actualCompletedDate,
      created: created,
      picId: picId,
      picName: picName,
      assignedEmployeeIds: assignedEmployeeIds,
      assignees: assignees
          .map((employee) => employee.toEntity())
          .toList(growable: false),
      tasks: tasks.map((task) => task.toEntity()).toList(growable: false),
      totalTasks: totalTasks,
      completedTasks: completedTasks,
      documentNumber: documentNumber,
      isCreator: isCreator,
    );
  }
}

/// One row of `/api/activity/assignees` and `/api/activities/{id}/assignees`.
///
/// The newer activity module returns `{adUserId, fullName, username, email}`;
/// the older shape used `id`/`employeeNumber`.
class ActivityEmployeeDto {
  const ActivityEmployeeDto({
    required this.id,
    required this.employeeNumber,
    required this.fullName,
    this.username = '',
    this.email = '',
  });

  final String id;
  final String employeeNumber;
  final String fullName;
  final String username;
  final String email;

  factory ActivityEmployeeDto.fromJson(Map<String, dynamic> json) {
    return ActivityEmployeeDto(
      id:
          _string(json['adUserId']) ??
          _string(json['id']) ??
          _string(json['employeeId']) ??
          '',
      employeeNumber: _string(json['employeeNumber']) ?? '',
      fullName:
          _string(json['fullName']) ??
          _string(json['name']) ??
          _string(json['employeeName']) ??
          '',
      username: _string(json['username']) ?? '',
      email: _string(json['email']) ?? '',
    );
  }

  /// Rebuilds a row from the SQLite cache.
  factory ActivityEmployeeDto.fromCache(Map<String, Object?> row) {
    return ActivityEmployeeDto(
      id: (row['ad_user_id'] as String?) ?? '',
      employeeNumber: (row['employee_number'] as String?) ?? '',
      fullName: (row['full_name'] as String?) ?? '',
      username: (row['username'] as String?) ?? '',
      email: (row['email'] as String?) ?? '',
    );
  }

  ActivityEmployee toEntity() {
    return ActivityEmployee(
      id: id,
      employeeNumber: employeeNumber,
      fullName: fullName,
      username: username,
      email: email,
    );
  }
}
