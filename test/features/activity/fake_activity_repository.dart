import 'package:hr_app/features/activity/domain/entities/activity.dart';
import 'package:hr_app/features/activity/domain/entities/activity_attachment.dart';
import 'package:hr_app/features/activity/domain/entities/activity_employee.dart';
import 'package:hr_app/features/activity/domain/entities/activity_task.dart';
import 'package:hr_app/features/activity/domain/repositories/activity_repository.dart';

/// In-memory repository used by the activity widget tests.
class FakeActivityRepository implements ActivityRepository {
  FakeActivityRepository({
    this.activitiesValue = const [],
    this.detailValue,
    this.employeesValue = const [],
    this.tasksValue = const [],
    this.createValue,
    this.createTaskValue,
    this.failure,
    this.createFailure,
    this.createTaskFailure,
    this.taskFailure,
    this.assignFailure,
    this.unassignFailure,
  });

  final List<Activity> activitiesValue;
  final Activity? detailValue;
  final List<ActivityEmployee> employeesValue;
  final List<ActivityTask> tasksValue;

  /// Returned by [create] when set; otherwise one is built from the arguments.
  final Activity? createValue;

  /// Returned by [createTask] when set; otherwise one is built.
  final ActivityTask? createTaskValue;

  /// Thrown by every read when set, to exercise the error states.
  final Object? failure;

  /// Thrown by [create] only.
  final Object? createFailure;

  /// Thrown by [createTask] and [uploadAttachments] only.
  final Object? createTaskFailure;

  /// Thrown by the task reads and actions when set.
  final Object? taskFailure;

  /// Thrown by [assign] only.
  final Object? assignFailure;

  /// Thrown by [unassign] only.
  final Object? unassignFailure;

  int activityLoads = 0;
  int employeeLoads = 0;
  int taskLoads = 0;
  String? lastAssigneeQuery;
  String? lastDetailId;
  String? lastTasksId;
  String? lastCompletedTaskId;
  String? lastCancelledTaskId;
  String? lastAssignedActivityId;
  List<String>? lastAssignedUserIds;
  String? lastUnassignedActivityId;
  String? lastUnassignedUserId;
  String? lastCancellationReason;
  String? lastCreateTitle;
  String? lastCreateDescription;
  DateTime? lastCreateStart;
  DateTime? lastCreateTarget;
  ActivityPriority? lastCreatePriority;
  List<String>? lastCreateAssignees;
  String? lastCreateTaskActivityId;
  String? lastCreateTaskTitle;
  String? lastCreateTaskDescription;
  DateTime? lastCreateTaskDue;
  List<String>? lastCreateTaskAttachments;
  List<ActivityAttachment>? lastUploadedAttachments;

  void _maybeFail() {
    final error = failure;
    if (error != null) throw error;
  }

  void _maybeFailTask() {
    final error = taskFailure;
    if (error != null) throw error;
  }

  @override
  Future<List<Activity>> activities() async {
    activityLoads++;
    _maybeFail();
    return activitiesValue;
  }

  @override
  Future<Activity> detail(String id) async {
    lastDetailId = id;
    _maybeFail();
    final value = detailValue;
    if (value == null) throw StateError('no activity detail');
    return value;
  }

  @override
  Future<List<ActivityEmployee>> searchAssignees(String query) async {
    employeeLoads++;
    lastAssigneeQuery = query;
    _maybeFail();
    return employeesValue;
  }

  @override
  Future<List<ActivityTask>> tasks(String activityId) async {
    taskLoads++;
    lastTasksId = activityId;
    _maybeFailTask();
    return tasksValue;
  }

  @override
  Future<ActivityTask> createTask({
    required String activityId,
    required String title,
    required String description,
    required DateTime plannedDueDate,
    List<String> attachmentNames = const [],
  }) async {
    lastCreateTaskActivityId = activityId;
    lastCreateTaskTitle = title;
    lastCreateTaskDescription = description;
    lastCreateTaskDue = plannedDueDate;
    lastCreateTaskAttachments = attachmentNames;
    final error = createTaskFailure;
    if (error != null) throw error;
    return createTaskValue ??
        ActivityTask(
          id: 'TASK-NEW',
          title: title,
          status: ActivityTaskStatus.inProgress,
          description: description,
          plannedDueDate: plannedDueDate,
          created: DateTime.now(),
        );
  }

  @override
  Future<List<String>> uploadAttachments(
    List<ActivityAttachment> attachments,
  ) async {
    lastUploadedAttachments = attachments;
    final error = createTaskFailure;
    if (error != null) throw error;
    return [for (final attachment in attachments) attachment.name];
  }

  @override
  Future<ActivityTask> completeTask(String taskId) async {
    lastCompletedTaskId = taskId;
    _maybeFailTask();
    return tasksValue.firstWhere(
      (task) => task.id == taskId,
      orElse: () => throw StateError('no task $taskId'),
    );
  }

  @override
  Future<ActivityTask> cancelTask(String taskId, {String reason = ''}) async {
    lastCancelledTaskId = taskId;
    lastCancellationReason = reason;
    _maybeFailTask();
    return tasksValue.firstWhere(
      (task) => task.id == taskId,
      orElse: () => throw StateError('no task $taskId'),
    );
  }

  @override
  Future<Activity> assign(String activityId, List<String> userIds) async {
    lastAssignedActivityId = activityId;
    lastAssignedUserIds = userIds;
    final error = assignFailure;
    if (error != null) throw error;
    final value = detailValue;
    if (value == null) throw StateError('no activity detail');
    return value;
  }

  @override
  Future<List<ActivityEmployee>> assigneesByIds(List<String> ids) async {
    final wanted = ids.toSet();
    return [
      for (final employee in employeesValue)
        if (wanted.contains(employee.id)) employee,
    ];
  }

  @override
  Future<Activity> unassign(String activityId, String userId) async {
    lastUnassignedActivityId = activityId;
    lastUnassignedUserId = userId;
    final error = unassignFailure;
    if (error != null) throw error;
    final value = detailValue;
    if (value == null) throw StateError('no activity detail');
    return value;
  }

  @override
  Future<Activity> create({
    required String title,
    required String description,
    required DateTime startDate,
    required DateTime targetDueDate,
    required ActivityPriority priority,
    List<String> assignedEmployeeIds = const [],
  }) async {
    lastCreateTitle = title;
    lastCreateDescription = description;
    lastCreateStart = startDate;
    lastCreateTarget = targetDueDate;
    lastCreatePriority = priority;
    lastCreateAssignees = assignedEmployeeIds;
    final error = createFailure;
    if (error != null) throw error;
    return createValue ??
        Activity(
          id: 'activity-new',
          title: title,
          description: description,
          status: ActivityStatus.inProgress,
          priority: priority,
          startDate: startDate,
          targetDueDate: targetDueDate,
          assignedEmployeeIds: assignedEmployeeIds,
        );
  }

  @override
  Future<Activity> complete(String id) async {
    _maybeFail();
    final value = detailValue;
    if (value == null) throw StateError('no activity detail');
    return value;
  }

  @override
  Future<Activity> cancel(String id, {required String reason}) async {
    _maybeFail();
    final value = detailValue;
    if (value == null) throw StateError('no activity detail');
    return value;
  }
}
