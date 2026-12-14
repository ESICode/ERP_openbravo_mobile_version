import '../../../../core/logging/app_log.dart';
import '../../domain/entities/activity.dart';
import '../../domain/entities/activity_attachment.dart';
import '../../domain/entities/activity_employee.dart';
import '../../domain/entities/activity_task.dart';
import '../../domain/repositories/activity_repository.dart';
import '../datasources/activity_assignee_local_datasource.dart';
import '../datasources/activity_remote_datasource.dart';
import '../models/activity_dto.dart';

class ActivityRepositoryImpl implements ActivityRepository {
  ActivityRepositoryImpl({
    required ActivityRemoteDataSource remote,
    ActivityAssigneeLocalDataSource? assigneeCache,
  }) : _remote = remote,
       _assigneeCache = assigneeCache;

  final ActivityRemoteDataSource _remote;
  final ActivityAssigneeLocalDataSource? _assigneeCache;

  /// Loaded once per repository instance (and therefore per signed-in user),
  /// so typing never repeats the directory request.
  List<ActivityEmployee>? _assigneeDirectory;

  @override
  Future<List<Activity>> activities() async {
    final rows = await _remote.activities();
    return rows.map((row) => row.toEntity()).toList(growable: false);
  }

  @override
  Future<Activity> detail(String id) async {
    final row = await _remote.detail(id);
    return row.toEntity();
  }

  @override
  Future<List<ActivityEmployee>> searchAssignees(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];
    final directory = await _assigneeDirectoryOrLoad();
    return _filterAssignees(directory, trimmed);
  }

  Future<List<ActivityEmployee>> _assigneeDirectoryOrLoad() async {
    final loaded = _assigneeDirectory;
    if (loaded != null) return loaded;

    try {
      final rows = await _remote.searchAssignees();
      final entities = rows
          .map((row) => row.toEntity())
          .toList(growable: false);
      _assigneeDirectory = entities;
      await _cacheAssignees(rows);
      return entities;
    } on Object {
      final local = _assigneeCache;
      if (local == null) rethrow;

      // Offline: serve the last directory written to SQLite. A missing cache
      // rethrows the network failure so the field can show its error state.
      final rows = await local.all();
      if (rows.isEmpty) rethrow;
      final entities = rows
          .map((row) => row.toEntity())
          .toList(growable: false);
      _assigneeDirectory = entities;
      return entities;
    }
  }

  Future<void> _cacheAssignees(List<ActivityEmployeeDto> rows) async {
    final local = _assigneeCache;
    if (local == null) return;
    try {
      await local.upsertAll(rows);
    } on Object {
      // Caching is best-effort; the search already succeeded.
    }
  }

  static List<ActivityEmployee> _filterAssignees(
    List<ActivityEmployee> rows,
    String query,
  ) {
    final needle = query.toLowerCase();
    return rows
        .where(
          (employee) =>
              employee.displayName.toLowerCase().contains(needle) ||
              employee.employeeNumber.toLowerCase().contains(needle) ||
              employee.username.toLowerCase().contains(needle) ||
              employee.email.toLowerCase().contains(needle),
        )
        .take(20)
        .toList(growable: false);
  }

  @override
  Future<List<ActivityTask>> tasks(String activityId) async {
    final rows = await _remote.tasks(activityId);
    return rows.map((row) => row.toEntity()).toList(growable: false);
  }

  @override
  Future<ActivityTask> createTask({
    required String activityId,
    required String title,
    required String description,
    required DateTime plannedDueDate,
    List<String> attachmentNames = const [],
  }) async {
    final row = await _remote.createTask(
      activityId: activityId,
      title: title,
      description: description,
      plannedDueDate: plannedDueDate,
      attachmentNames: attachmentNames,
    );
    return row.toEntity();
  }

  @override
  Future<List<String>> uploadAttachments(List<ActivityAttachment> attachments) {
    return _remote.uploadAttachments(attachments);
  }

  @override
  Future<ActivityTask> completeTask(String taskId) async {
    final row = await _remote.completeTask(taskId);
    return row.toEntity();
  }

  @override
  Future<ActivityTask> cancelTask(String taskId, {String reason = ''}) async {
    final row = await _remote.cancelTask(taskId, reason: reason);
    return row.toEntity();
  }

  @override
  Future<Activity> assign(String activityId, List<String> userIds) async {
    final row = await _remote.assign(activityId, userIds);
    return row.toEntity();
  }

  @override
  Future<List<ActivityEmployee>> assigneesByIds(List<String> ids) async {
    final wanted = <String>[];
    for (final id in ids) {
      final trimmed = id.trim();
      if (trimmed.isNotEmpty && !wanted.contains(trimmed)) wanted.add(trimmed);
    }
    if (wanted.isEmpty) return const [];

    final directory = await _assigneeDirectoryOrLoad();
    final byId = {for (final employee in directory) employee.id: employee};
    return [
      for (final id in wanted)
        if (byId[id] != null) byId[id]!,
    ];
  }

  @override
  Future<Activity> unassign(String activityId, String userId) async {
    final row = await _remote.unassign(activityId, userId);
    return row.toEntity();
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
    final row = await _remote.create(
      title: title,
      description: description,
      startDate: startDate,
      targetDueDate: targetDueDate,
      priority: priority,
      assignedEmployeeIds: assignedEmployeeIds,
    );

    final created = row.toEntity();
    final missing = <String>[];
    for (final id in assignedEmployeeIds) {
      final trimmed = id.trim();
      if (trimmed.isEmpty) continue;
      if (created.assignees.any((employee) => employee.id == trimmed)) continue;
      if (!missing.contains(trimmed)) missing.add(trimmed);
    }

    // The create endpoint accepts `assignedUserIds`, but some middleware
    // versions ignore it. Assign any recipient the response did not persist so
    // the selected employees always gain view access. Best-effort: the
    // activity already exists, so a failed follow-up must not surface as a
    // failed create (that would invite a duplicate retry).
    if (missing.isEmpty || created.id.isEmpty) return created;
    try {
      final updated = await _remote.assign(created.id, missing);
      return updated.toEntity();
    } on Object catch (error) {
      AppLog.of('activity')
          .warning('assign after create failed for ${created.id}: $error');
      return created;
    }
  }

  @override
  Future<Activity> complete(String id) async {
    final row = await _remote.complete(id);
    return row.toEntity();
  }

  @override
  Future<Activity> cancel(String id, {required String reason}) async {
    final row = await _remote.cancel(id, reason: reason);
    return row.toEntity();
  }
}
