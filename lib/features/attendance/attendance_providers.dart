import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/error/failure.dart';
import '../../core/logging/app_log.dart';
import '../../core/network/api_client.dart';
import '../../core/runtime/app_runtime.dart';
import '../../core/services/attachment_downloader.dart';
import '../auth/presentation/state/auth_controller.dart';
import 'data/datasources/attendance_remote_datasource.dart';
import 'data/repositories/attendance_repository_impl.dart';
import 'domain/entities/attendance_record.dart';
import 'domain/entities/attendance_today.dart';
import 'domain/repositories/attendance_repository.dart';
import 'services/clock_camera.dart';
import 'services/clock_location.dart';

/// Client for the middleware host.
final attendanceApiDioProvider = Provider<Dio>((ref) {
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

final attendanceRemoteDataSourceProvider = Provider<AttendanceRemoteDataSource>(
  (ref) => AttendanceRemoteDataSource(dio: ref.watch(attendanceApiDioProvider)),
);

final attendanceRepositoryProvider = Provider<AttendanceRepository>(
  (ref) => AttendanceRepositoryImpl(
    remote: ref.watch(attendanceRemoteDataSourceProvider),
  ),
);

/// Today's clock-in/clock-out record shown on the dashboard.
final attendanceTodayProvider = FutureProvider<AttendanceToday?>((ref) {
  final me = ref.watch(
    currentSessionProvider.select((session) => session?.userId.trim() ?? ''),
  );
  if (me.isEmpty) return Future.value(null);
  return ref.watch(attendanceRepositoryProvider).today();
});

final attendanceAttachmentDownloaderProvider = Provider<AttachmentDownloader>(
  (ref) => AttachmentDownloader(
    dio: ref.watch(attendanceApiDioProvider),
    notifications: ref.watch(localNotificationServiceProvider),
    history: ref.watch(downloadHistoryProvider),
  ),
);

/// Creates a fresh camera session for each clock-page visit.
final clockCameraFactoryProvider = Provider<ClockCamera Function()>(
  (ref) => DeviceClockCamera.new,
);

/// Creates a fresh location resolver for each clock-page visit.
final clockLocationFactoryProvider = Provider<ClockLocationService Function()>(
  (ref) => DeviceClockLocation.new,
);

/// Filters applied to the employee's manual-attendance history.
class AttendanceQuery {
  const AttendanceQuery({required this.month, this.status});

  final DateTime month;
  final AttendanceStatus? status;

  DateTime get yearMonth => DateTime(month.year, month.month);

  @override
  bool operator ==(Object other) =>
      other is AttendanceQuery &&
      other.month.year == month.year &&
      other.month.month == month.month &&
      other.status == status;

  @override
  int get hashCode => Object.hash(month.year, month.month, status);
}

final attendanceListProvider =
    AsyncNotifierProvider<AttendanceListController, List<AttendanceRecord>>(
      AttendanceListController.new,
    );

/// Server-backed manual-attendance history for the signed-in employee.
///
/// The list is fetched per month. Approved and rejected rows also load their
/// approval chain so the card footer can show the decision date or the
/// approver's note; a failing history call only falls back to a plain footer.
class AttendanceListController extends AsyncNotifier<List<AttendanceRecord>> {
  AttendanceQuery _query = AttendanceQuery(
    month: DateTime(DateTime.now().year, DateTime.now().month),
  );

  AttendanceQuery get query => _query;

  @override
  Future<List<AttendanceRecord>> build() {
    // Rebuild for a different account so the previous user's rows never stay
    // visible from the cache.
    final me = ref.watch(
      currentSessionProvider.select((session) => session?.userId.trim() ?? ''),
    );
    if (me.isEmpty) return Future.value(const []);
    return _fetch(_query, me);
  }

  Future<List<AttendanceRecord>> _fetch(
    AttendanceQuery query,
    String me,
  ) async {
    final repository = ref.read(attendanceRepositoryProvider);
    final List<AttendanceRecord> rows;
    try {
      rows = await repository
          .myRequests(month: query.yearMonth, status: query.status)
          .timeout(const Duration(seconds: 25));
    } on TimeoutException {
      throw const TimeoutFailure();
    }

    final mine = me.toLowerCase();
    final kept = <AttendanceRecord>[];
    for (final row in rows) {
      if (row.id.trim().isEmpty) continue;
      // `/api/attendance/manual/my` should already be scoped to the token, but
      // the middleware has returned other accounts' rows when the scope was
      // ignored. Only drop rows that name a different owner.
      final owner = row.ownerId.trim().toLowerCase();
      if (owner.isNotEmpty && owner != mine) continue;
      if (row.date.year != query.month.year ||
          row.date.month != query.month.month) {
        continue;
      }
      // The endpoint filters by status too; guard locally in case middleware
      // versions ignore the parameter.
      if (query.status != null && row.status != query.status) continue;
      kept.add(row);
    }
    if (kept.length != rows.length) {
      AppLog.of('attendance').info(
        'kept ${kept.length}/${rows.length} manual attendance rows for user=$me',
      );
    }

    final withHistory = await Future.wait(kept.map(_withApprovalHistory));
    withHistory.sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      if (byDate != 0) return byDate;
      return b.created.compareTo(a.created);
    });
    return List.unmodifiable(withHistory);
  }

  /// Loads the approval chain only where the footer needs it.
  Future<AttendanceRecord> _withApprovalHistory(AttendanceRecord record) async {
    if (record.status == AttendanceStatus.pending) return record;
    final repository = ref.read(attendanceRepositoryProvider);
    try {
      final steps = await repository
          .approvalHistory(record.id)
          .timeout(const Duration(seconds: 12));
      return record.copyWith(approvals: steps);
    } on Object {
      // The status pill still tells the user what happened.
      return record;
    }
  }

  Future<void> setQuery(AttendanceQuery query, {bool force = false}) async {
    if (!force && query == _query) return;
    _query = query;
    final me = ref.read(currentSessionProvider)?.userId.trim() ?? '';
    if (me.isEmpty) {
      state = const AsyncData([]);
      return;
    }
    // Keep the current rows visible while the new filter loads.
    if (!state.hasValue) state = const AsyncLoading();
    state = await AsyncValue.guard(() => _fetch(query, me));
  }

  /// Adds a freshly created manual-attendance record to the visible list.
  Future<void> addCreated(
    AttendanceRecord record, {
    required DateTime month,
  }) async {
    final normalized = DateTime(month.year, month.month);
    final sameView =
        _query.month.year == normalized.year &&
        _query.month.month == normalized.month &&
        _query.status == null &&
        state.hasValue;
    if (sameView) {
      final current = state.requireValue;
      state = AsyncData([
        record,
        for (final row in current)
          if (row.id != record.id) row,
      ]);
      return;
    }

    final query = AttendanceQuery(month: normalized);
    _query = query;
    final me = ref.read(currentSessionProvider)?.userId.trim() ?? '';
    if (me.isEmpty) {
      state = AsyncData([record]);
      return;
    }
    final next = await AsyncValue.guard(() => _fetch(query, me));
    final rows = next.hasValue ? next.requireValue : const <AttendanceRecord>[];
    state = AsyncData([
      record,
      for (final row in rows)
        if (row.id != record.id) row,
    ]);
  }

  /// Reloads with the current filters without clearing the visible list.
  Future<void> refresh() async {
    final me = ref.read(currentSessionProvider)?.userId.trim() ?? '';
    if (me.isEmpty) {
      state = const AsyncData([]);
      return;
    }
    state = await AsyncValue.guard(() => _fetch(_query, me));
  }
}
