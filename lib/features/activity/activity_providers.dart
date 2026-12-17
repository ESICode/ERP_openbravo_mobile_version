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
}

final activityListProvider =
    AsyncNotifierProvider<ActivityListController, List<Activity>>(
      ActivityListController.new,
    );

/// Activity list with client-side status/month filtering.
///
/// `/api/activity/my` returns every activity for the signed-in account, so the
/// controller applies the status and month filters locally. The filter itself
/// lives in [activityFilterProvider] so it survives list refreshes.
class ActivityListController extends AsyncNotifier<List<Activity>> {
  @override
  Future<List<Activity>> build() {
    final me = ref.watch(
      currentSessionProvider.select((session) => session?.userId.trim() ?? ''),
    );
    final query = ref.watch(activityFilterProvider);
    if (me.isEmpty) return Future.value(const []);
    return _fetch(query);
  }

  Future<List<Activity>> _fetch(ActivityQuery query) async {
    final repository = ref.read(activityRepositoryProvider);
    final List<Activity> rows;
    try {
      rows = await repository.activities().timeout(const Duration(seconds: 25));
    } on TimeoutException {
      throw const TimeoutFailure();
    }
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

  /// Reloads with the current filters without clearing the visible list.
  Future<void> refresh() async {
    state = await AsyncValue.guard(
      () => _fetch(ref.read(activityFilterProvider)),
    );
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

final activityDetailProvider = FutureProvider.autoDispose
    .family<ActivityDetail, String>((ref, id) async {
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
    });
