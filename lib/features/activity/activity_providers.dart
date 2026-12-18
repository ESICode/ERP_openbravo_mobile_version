import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/error/failure.dart';
import '../../core/network/api_client.dart';
import '../../core/runtime/app_runtime.dart';
import '../../core/services/attachment_downloader.dart';
import '../auth/presentation/state/auth_controller.dart';
import 'data/datasources/activity_assignee_local_datasource.dart';
import 'data/datasources/activity_remote_datasource.dart';
import 'data/repositories/activity_repository_impl.dart';
import 'domain/entities/activity.dart';
import 'domain/entities/activity_employee.dart';
import 'domain/entities/activity_task.dart';
import 'domain/repositories/activity_repository.dart';

/// Client for the middleware host.
final activityApiDioProvider = Provider<Dio>((ref) {
  final runtime = ref.watch(appRuntimeProvider);
  return buildDio(
    cookieJar: runtime.cookieJar,
    credentials: runtime.credentials,
    responseCache: ref.watch(responseCacheProvider),
    networkStatus: runtime.networkStatus,
    onUnauthorized: () =>
        ref.read(authControllerProvider.notifier).sessionExpired(),
  );
});

final activityRemoteDataSourceProvider = Provider<ActivityRemoteDataSource>(
  (ref) => ActivityRemoteDataSource(dio: ref.watch(activityApiDioProvider)),
);

/// Downloads a task attachment from `GET /api/files/{fileName}`.
/// Overridable in widget tests so the save step can be faked.
final activityAttachmentDownloaderProvider = Provider<AttachmentDownloader>(
  (ref) => AttachmentDownloader(
    dio: ref.watch(activityApiDioProvider),
    notifications: ref.watch(localNotificationServiceProvider),
    history: ref.watch(downloadHistoryProvider),
  ),
);

final activityAssigneeLocalProvider = Provider<ActivityAssigneeLocalDataSource>(
  (ref) =>
      ActivityAssigneeLocalDataSource(database: ref.watch(appDatabaseProvider)),
);

final activityRepositoryProvider = Provider<ActivityRepository>((ref) {
  // Rebuild when the account changes so the in-memory assignee directory is
  // not shared between users.
  ref.watch(currentSessionProvider.select((session) => session?.userId));
  return ActivityRepositoryImpl(
    remote: ref.watch(activityRemoteDataSourceProvider),
    assigneeCache: ref.watch(activityAssigneeLocalProvider),
  );
});

/// Filters applied locally to the activity list.
class ActivityQuery {
  const ActivityQuery({required this.month, this.status});

  final DateTime month;
  final ActivityStatus? status;

  DateTime get yearMonth => DateTime(month.year, month.month);

  @override
  bool operator ==(Object other) =>
      other is ActivityQuery &&
      other.month.year == month.year &&
      other.month.month == month.month &&
      other.status == status;

  @override
  int get hashCode => Object.hash(month.year, month.month, status);
}

/// The active activity filters.
///
/// Keeping the query in its own provider means the page and the list can never
/// disagree, and invalidating the list after a task/assignee change refetches
/// with the visible filter instead of silently resetting to the current month.
final activityFilterProvider =
    NotifierProvider<ActivityFilterController, ActivityQuery>(
      ActivityFilterController.new,
    );

class ActivityFilterController extends Notifier<ActivityQuery> {
  @override
  ActivityQuery build() => ActivityQuery(month: _currentMonth);

  static DateTime get _currentMonth {
    final now = DateTime.now();
    return DateTime(now.year, now.month);
  }

  void setMonth(DateTime month) {
    final normalized = DateTime(month.year, month.month);
    if (state.month.year == normalized.year &&
        state.month.month == normalized.month) {
      return;
    }
    state = ActivityQuery(month: normalized, status: state.status);
  }

  void setStatus(ActivityStatus? status) {
    if (state.status == status) return;
    state = ActivityQuery(month: state.month, status: status);
  }

  /// Fresh page entry: back to the current month and every status.
  void resetToCurrentMonth() {
    final month = _currentMonth;
    if (state.month.year == month.year &&
        state.month.month == month.month &&
        state.status == null) {
      return;
    }
    state = ActivityQuery(month: month);
  }

  /// Shows the month of a freshly created activity and clears the status
  /// filter so the new row cannot be hidden.
  void showCreatedMonth(DateTime month) {
    final normalized = DateTime(month.year, month.month);
    if (state.month.year == normalized.year &&
        state.month.month == normalized.month &&
        state.status == null) {
      return;
    }
    state = ActivityQuery(month: normalized);
  }
}

final activityListProvider =
    AsyncNotifierProvider<ActivityListController, List<Activity>>(
      ActivityListController.new,
    );

/// Activity list with client-side status/month filtering.
///
/// `/api/activity/my` returns every activity for the signed-in account, so the
/// controller loads that list once per account and filters it locally. The
/// filter itself lives in [activityFilterProvider] so it survives refreshes.
class ActivityListController extends AsyncNotifier<List<Activity>> {
  String? _loadedFor;
  List<Activity>? _all;

  @override
  Future<List<Activity>> build() {
    final me = ref.watch(
      currentSessionProvider.select((session) => session?.userId.trim() ?? ''),
    );
    final query = ref.read(activityFilterProvider);
    // Filter changes never rebuild this provider or hit the network; they
    // re-filter the cached list in memory. An explicit invalidation still
    // rebuilds and refreshes from the repository with the visible filter.
    ref.listen(activityFilterProvider, (_, next) {
      final all = _all;
      if (all == null) return;
      state = AsyncData(_filter(all, next));
    });
    if (me.isEmpty) {
      _loadedFor = me;
      _all = const [];
      return Future.value(const []);
    }
    if (_loadedFor != me) {
      _loadedFor = me;
      _all = null;
    }
    return _fetch(query);
  }

  static List<Activity> _filter(List<Activity> rows, ActivityQuery query) {
    return rows
        .where((activity) {
          if (query.status != null && activity.status != query.status) {
            return false;
          }
          return activity.startDate.year == query.month.year &&
              activity.startDate.month == query.month.month;
        })
        .toList(growable: false);
  }

  Future<List<Activity>> _fetch(ActivityQuery query) async {
    final repository = ref.read(activityRepositoryProvider);
    final List<Activity> rows;
    try {
      rows = await repository.activities().timeout(const Duration(seconds: 25));
    } on TimeoutException {
      throw const TimeoutFailure();
    }
    _all = List.unmodifiable(rows);
    // The filter may change while the request is in flight (for example the
    // page resets to the current month on entry); filter with the latest one.
    return _filter(_all!, ref.read(activityFilterProvider));
  }

  /// Reloads with the current filters without clearing the visible list.
  Future<void> refresh() async {
    final query = ref.read(activityFilterProvider);
    final me = ref.read(currentSessionProvider)?.userId.trim() ?? '';
    if (me.isEmpty) {
      state = const AsyncData([]);
      return;
    }
    final next = await AsyncValue.guard(() => _fetch(query));
    if (next.hasValue) {
      state = next;
    } else if (!state.hasValue) {
      state = next;
    }
  }

  /// Adds a freshly created activity and switches the filter to its month.
  Future<void> addCreated(Activity activity) async {
    final rows = _all ?? const <Activity>[];
    _all = [
      activity,
      for (final row in rows)
        if (row.id != activity.id) row,
    ];
    final month = DateTime(activity.startDate.year, activity.startDate.month);
    final query = ActivityQuery(month: month);
    ref.read(activityFilterProvider.notifier).showCreatedMonth(month);
    state = AsyncData(_filter(_all!, query));
  }

  /// Replaces one activity after a status change without refetching.
  void replaceActivity(Activity updated) {
    final rows = _all;
    if (rows == null) return;
    _all = [
      for (final row in rows)
        if (row.id == updated.id) updated else row,
    ];
    final query = ref.read(activityFilterProvider);
    if (state.hasValue) {
      state = AsyncData(_filter(_all!, query));
    }
  }

  Future<void> complete(Activity activity) async {
    final updated = await ref
        .read(activityRepositoryProvider)
        .complete(activity.id);
    replaceActivity(updated);
  }

  Future<void> cancel(Activity activity, String reason) async {
    final updated = await ref
        .read(activityRepositoryProvider)
        .cancel(activity.id, reason: reason);
    replaceActivity(updated);
  }
}

/// Assignee search for the create form.
///
/// The field debounces keystrokes and only calls this provider with a non-empty
/// query, so nothing is fetched before the user types.
final activityAssigneeSearchProvider = FutureProvider.autoDispose
    .family<List<ActivityEmployee>, String>((ref, query) {
      final trimmed = query.trim();
      if (trimmed.isEmpty) return const [];
      return ref.watch(activityRepositoryProvider).searchAssignees(trimmed);
    });

/// Activity detail plus its assignees and tasks.
class ActivityDetail {
  const ActivityDetail({
    required this.activity,
    required this.assignees,
    required this.tasks,
  });

  final Activity activity;
  final List<ActivityEmployee> assignees;
  final List<ActivityTask> tasks;
}

/// Fills in names when a detail response only carries assignee ids.
///
/// The live API nests full `assignees`, but older middleware versions return
/// only `assignedEmployeeIds`. Resolve those through the directory so the
/// “Penerima aktivitas” chips never render blank. A directory failure keeps the
/// activity usable instead of failing the whole detail page.
Future<List<ActivityEmployee>> _resolveAssigneeNames(
  Ref ref,
  List<ActivityEmployee> current,
  List<String> ids,
) async {
  final missing = current.isEmpty
      ? ids
      : [
          for (final employee in current)
            if (employee.displayName.trim().isEmpty) employee.id,
        ];
  if (missing.isEmpty) return current;

  try {
    final resolved = await ref
        .read(activityRepositoryProvider)
        .assigneesByIds(missing);
    if (current.isEmpty) return resolved;
    final byId = {for (final employee in resolved) employee.id: employee};
    return [for (final employee in current) byId[employee.id] ?? employee];
  } on Object {
    return current;
  }
}

final activityDetailProvider = AsyncNotifierProvider.autoDispose
    .family<ActivityDetailController, ActivityDetail, String>(
      ActivityDetailController.new,
    );

/// Loads one activity with its assignees and tasks, then applies task and
/// assignee mutations in memory so the detail page never reloads or flashes.
class ActivityDetailController extends AsyncNotifier<ActivityDetail> {
  ActivityDetailController(this.id);

  final String id;

  @override
  Future<ActivityDetail> build() async {
    final repository = ref.watch(activityRepositoryProvider);

    // Start both requests together. The tasks endpoint is the source of the
    // list; the nested tasks from the detail response are a safety net.
    final activityFuture = repository.detail(id);
    var tasksFailed = false;
    Object? tasksError;
    final tasksFuture = repository
        .tasks(id)
        .then<List<ActivityTask>>(
          (value) => value,
          onError: (Object error, StackTrace stackTrace) {
            tasksFailed = true;
            tasksError = error;
            return const <ActivityTask>[];
          },
        );

    final activity = await activityFuture;
    var tasks = await tasksFuture;
    if (tasks.isEmpty && activity.tasks.isNotEmpty) {
      tasks = activity.tasks;
    } else if (tasksFailed && tasks.isEmpty) {
      Error.throwWithStackTrace(tasksError!, StackTrace.current);
    }

    final assignees = await _resolveAssigneeNames(
      ref,
      activity.assignees,
      activity.assignedEmployeeIds,
    );

    return ActivityDetail(
      activity: activity,
      assignees: assignees,
      tasks: tasks,
    );
  }

  Future<void> addTask(ActivityTask task) async {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      ActivityDetail(
        activity: current.activity,
        assignees: current.assignees,
        tasks: [
          task,
          for (final row in current.tasks)
            if (row.id != task.id) row,
        ],
      ),
    );
  }

  void _replaceTask(ActivityTask updated) {
    final current = state.value;
    if (current == null) return;
    final tasks = <ActivityTask>[];
    var found = false;
    for (final row in current.tasks) {
      if (row.id == updated.id) {
        tasks.add(updated);
        found = true;
      } else {
        tasks.add(row);
      }
    }
    if (!found) tasks.insert(0, updated);
    state = AsyncData(
      ActivityDetail(
        activity: current.activity,
        assignees: current.assignees,
        tasks: tasks,
      ),
    );
  }

  Future<void> completeTask(ActivityTask task) async {
    final updated = await ref
        .read(activityRepositoryProvider)
        .completeTask(task.id);
    _replaceTask(updated);
  }

  Future<void> cancelTask(ActivityTask task, {String reason = ''}) async {
    final updated = await ref
        .read(activityRepositoryProvider)
        .cancelTask(task.id, reason: reason);
    _replaceTask(updated);
  }

  Future<void> removeAssignee(ActivityEmployee employee) async {
    final updated = await ref
        .read(activityRepositoryProvider)
        .unassign(id, employee.id);
    final current = state.value;
    if (current == null) return;
    final assignees = [
      for (final row in current.assignees)
        if (row.id != employee.id) row,
    ];
    final activity = _copyActivityWithout(updated, employee.id);
    state = AsyncData(
      ActivityDetail(
        activity: activity,
        assignees: assignees,
        tasks: current.tasks,
      ),
    );
  }

  static Activity _copyActivityWithout(Activity activity, String employeeId) {
    return Activity(
      id: activity.id,
      documentNumber: activity.documentNumber,
      title: activity.title,
      description: activity.description,
      status: activity.status,
      priority: activity.priority,
      startDate: activity.startDate,
      targetDueDate: activity.targetDueDate,
      actualCompletedDate: activity.actualCompletedDate,
      created: activity.created,
      picId: activity.picId,
      picName: activity.picName,
      assignedEmployeeIds: [
        for (final id in activity.assignedEmployeeIds)
          if (id != employeeId) id,
      ],
      assignees: [
        for (final row in activity.assignees)
          if (row.id != employeeId) row,
      ],
      tasks: activity.tasks,
      totalTasks: activity.totalTasks,
      completedTasks: activity.completedTasks,
      isCreator: activity.isCreator,
    );
  }
}
