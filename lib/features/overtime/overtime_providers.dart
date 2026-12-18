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
import 'data/datasources/overtime_remote_datasource.dart';
import 'data/repositories/overtime_repository_impl.dart';
import 'domain/entities/overtime_request.dart';
import 'domain/repositories/overtime_repository.dart';

/// Client for the middleware host.
///
/// Overtime endpoints carry absolute URLs built from `API_BASE_URL`, so this
/// client only needs the shared interceptors.
final overtimeApiDioProvider = Provider<Dio>((ref) {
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

/// Downloads an overtime attachment from `GET /api/files/{fileName}`.
/// Overridable in widget tests so the save step can be faked.
final overtimeAttachmentDownloaderProvider = Provider<AttachmentDownloader>(
  (ref) => AttachmentDownloader(
    dio: ref.watch(overtimeApiDioProvider),
    notifications: ref.watch(localNotificationServiceProvider),
    history: ref.watch(downloadHistoryProvider),
  ),
);

final overtimeRemoteDataSourceProvider = Provider<OvertimeRemoteDataSource>(
  (ref) => OvertimeRemoteDataSource(dio: ref.watch(overtimeApiDioProvider)),
);

final overtimeRepositoryProvider = Provider<OvertimeRepository>(
  (ref) => OvertimeRepositoryImpl(
    remote: ref.watch(overtimeRemoteDataSourceProvider),
  ),
);

/// Filters applied to the employee's overtime list.
class OvertimeQuery {
  const OvertimeQuery({required this.month, this.status});

  final DateTime month;
  final OvertimeStatus? status;

  DateTime get yearMonth => DateTime(month.year, month.month);

  @override
  bool operator ==(Object other) =>
      other is OvertimeQuery &&
      other.month.year == month.year &&
      other.month.month == month.month &&
      other.status == status;

  @override
  int get hashCode => Object.hash(month.year, month.month, status);
}

/// One request plus the approval chain fetched from the API.
class OvertimeDetail {
  const OvertimeDetail({required this.request, required this.approvals});

  final OvertimeRequest request;
  final List<OvertimeApproval> approvals;
}

final overtimeRequestsProvider =
    AsyncNotifierProvider<OvertimeRequestsController, List<OvertimeRequest>>(
      OvertimeRequestsController.new,
    );

/// Server-backed overtime list for the signed-in employee.
///
/// The create form submits through [overtimeRepositoryProvider] and then pops
/// with the month of the new request, which makes the list refetch.
class OvertimeRequestsController extends AsyncNotifier<List<OvertimeRequest>> {
  OvertimeQuery _query = OvertimeQuery(
    month: DateTime(DateTime.now().year, DateTime.now().month),
  );

  OvertimeQuery get query => _query;

  @override
  Future<List<OvertimeRequest>> build() {
    // Rebuild when the signed-in account changes; the provider is not
    // autoDispose, so otherwise a previous user's rows would stay cached.
    final me = ref.watch(
      currentSessionProvider.select((session) => session?.userId.trim() ?? ''),
    );
    if (me.isEmpty) return Future.value(const []);
    return _fetch(_query, me);
  }

  Future<List<OvertimeRequest>> _fetch(OvertimeQuery query, String me) async {
    final repository = ref.read(overtimeRepositoryProvider);
    final List<OvertimeRequest> rows;
    try {
      rows = await repository
          .myRequests(month: query.yearMonth, status: query.status)
          .timeout(const Duration(seconds: 25));
    } on TimeoutException {
      throw const TimeoutFailure();
    }

    final mine = me.toLowerCase();
    final kept = <OvertimeRequest>[];
    for (final row in rows) {
      if (row.id.trim().isEmpty) continue;
      final owner = row.ownerId.trim().toLowerCase();
      if (owner.isEmpty || owner != mine) continue;
      kept.add(row);
    }
    if (kept.length != rows.length) {
      AppLog.of(
        'overtime',
      ).info('kept ${kept.length}/${rows.length} overtime rows for user=$me');
    }
    return kept;
  }

  Future<void> setQuery(OvertimeQuery query, {bool force = false}) async {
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

  /// Adds a freshly created request to the visible list without a reload.
  Future<void> addCreated(
    OvertimeRequest request, {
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
        request,
        for (final row in current)
          if (row.id != request.id) row,
      ]);
      return;
    }

    final query = OvertimeQuery(month: normalized);
    _query = query;
    final me = ref.read(currentSessionProvider)?.userId.trim() ?? '';
    if (me.isEmpty) {
      state = AsyncData([request]);
      return;
    }
    final next = await AsyncValue.guard(() => _fetch(query, me));
    final rows = next.hasValue ? next.requireValue : const <OvertimeRequest>[];
    state = AsyncData([
      request,
      for (final row in rows)
        if (row.id != request.id) row,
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

final overtimeDetailProvider = FutureProvider.autoDispose
    .family<OvertimeDetail, String>((ref, id) async {
      final repository = ref.watch(overtimeRepositoryProvider);
      final request = await repository.detail(id);
      final approvals = await repository.approvalHistory(id);
      return OvertimeDetail(request: request, approvals: approvals);
    });
