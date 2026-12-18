import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/error/failure.dart';
import '../../core/logging/app_log.dart';
import '../../core/network/api_client.dart';
import '../../core/runtime/app_runtime.dart';
import '../../core/services/attachment_downloader.dart';
import '../auth/domain/entities/auth_session.dart';
import '../auth/presentation/state/auth_controller.dart';
import 'data/datasources/leave_remote_datasource.dart';
import 'data/repositories/leave_repository_impl.dart';
import 'domain/entities/leave_delegate.dart';
import 'domain/entities/leave_request.dart';
import 'domain/entities/pending_leave_approval.dart';
import 'domain/repositories/leave_repository.dart';

/// Client for the middleware host.
///
/// Leave, file and approval endpoints carry absolute URLs built from
/// `API_BASE_URL`, so this client only needs the shared interceptors.
final leaveApiDioProvider = Provider<Dio>((ref) {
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

/// Downloads a leave attachment from `GET /api/files/{fileName}`.
/// Overridable in widget tests so the save step can be faked.
final leaveAttachmentDownloaderProvider = Provider<AttachmentDownloader>(
  (ref) => AttachmentDownloader(
    dio: ref.watch(leaveApiDioProvider),
    notifications: ref.watch(localNotificationServiceProvider),
    history: ref.watch(downloadHistoryProvider),
  ),
);

final leaveRemoteDataSourceProvider = Provider<LeaveRemoteDataSource>(
  (ref) => LeaveRemoteDataSource(dio: ref.watch(leaveApiDioProvider)),
);

final leaveRepositoryProvider = Provider<LeaveRepository>(
  (ref) =>
      LeaveRepositoryImpl(remote: ref.watch(leaveRemoteDataSourceProvider)),
);

/// Filters applied to the employee's request list.
class LeaveQuery {
  const LeaveQuery({required this.month, this.status});

  final DateTime month;
  final LeaveStatus? status;

  DateTime get yearMonth => DateTime(month.year, month.month);

  @override
  bool operator ==(Object other) =>
      other is LeaveQuery &&
      other.month.year == month.year &&
      other.month.month == month.month &&
      other.status == status;

  @override
  int get hashCode => Object.hash(month.year, month.month, status);
}

/// One request plus the approval chain fetched from the API.
class LeaveDetail {
  const LeaveDetail({required this.request, required this.approvals});

  final LeaveRequest request;
  final List<LeaveApproval> approvals;
}

final leaveRequestsProvider =
    AsyncNotifierProvider<LeaveRequestsController, List<LeaveRequest>>(
      LeaveRequestsController.new,
    );

/// Server-backed request list for the signed-in employee.
///
/// The create form submits through [leaveRepositoryProvider] and then pops with
/// the month of the new request, which makes this controller refetch.
class LeaveRequestsController extends AsyncNotifier<List<LeaveRequest>> {
  LeaveQuery _query = LeaveQuery(
    month: DateTime(DateTime.now().year, DateTime.now().month),
  );

  LeaveQuery get query => _query;

  @override
  Future<List<LeaveRequest>> build() {
    // The provider is not autoDispose, so watch the account id to rebuild when
    // a different user signs in. Without this, the previous account's cached
    // rows stay visible until something else triggers a refetch.
    final me = ref.watch(
      currentSessionProvider.select((session) => session?.userId.trim() ?? ''),
    );
    if (me.isEmpty) return Future.value(const []);
    return _fetch(_query, me);
  }

  Future<List<LeaveRequest>> _fetch(LeaveQuery query, String me) async {
    final repository = ref.read(leaveRepositoryProvider);
    final List<LeaveRequest> rows;
    try {
      rows = await repository
          .myRequests(month: query.yearMonth, status: query.status)
          .timeout(const Duration(seconds: 25));
    } on TimeoutException {
      throw const TimeoutFailure();
    }

    // `/api/leave/my` should already be scoped to the token. Keep a client-side
    // guard because the middleware has returned rows for other accounts when
    // the scope is ignored. `adUserId` is part of the documented DTO, so a row
    // without one cannot be proven to belong to this user and is dropped.
    final mine = me.toLowerCase();
    final kept = <LeaveRequest>[];
    for (final row in rows) {
      if (row.id.trim().isEmpty) continue;
      final owner = row.ownerId.trim().toLowerCase();
      if (owner.isEmpty || owner != mine) continue;
      kept.add(row);
    }
    if (kept.length != rows.length) {
      AppLog.of('leave')
          .info('kept ${kept.length}/${rows.length} leave rows for user=$me');
    }
    return kept;
  }

  /// Applies [query]. An unchanged filter is a no-op unless [force] is set.
  Future<void> setQuery(LeaveQuery query, {bool force = false}) async {
    if (!force && query == _query) return;
    _query = query;
    final me = ref.read(currentSessionProvider)?.userId.trim() ?? '';
    if (me.isEmpty) {
      state = const AsyncData([]);
      return;
    }
    // Keep the current rows visible while the new filter loads so the list
    // never flashes into a full loading state.
    if (!state.hasValue) state = const AsyncLoading();
    state = await AsyncValue.guard(() => _fetch(query, me));
  }

  /// Adds a freshly created request to the visible list without a reload.
  ///
  /// When the new row is on the month already shown with no status filter the
  /// insert is purely in memory. Otherwise the new filter is loaded in the
  /// background while the existing list stays visible.
  Future<void> addCreated(
    LeaveRequest request, {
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

    final query = LeaveQuery(month: normalized);
    _query = query;
    final me = ref.read(currentSessionProvider)?.userId.trim() ?? '';
    if (me.isEmpty) {
      state = AsyncData([request]);
      return;
    }
    final next = await AsyncValue.guard(() => _fetch(query, me));
    final rows = next.hasValue ? next.requireValue : const <LeaveRequest>[];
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

/// Delegates offered by the create form (`GET /api/leave/delegates`).
final leaveDelegatesProvider = FutureProvider.autoDispose<List<LeaveDelegate>>((
  ref,
) {
  return ref.watch(leaveRepositoryProvider).delegates();
});

final leaveDetailProvider = FutureProvider.autoDispose
    .family<LeaveDetail, String>((ref, id) async {
      final repository = ref.watch(leaveRepositoryProvider);
      final request = await repository.detail(id);
      final approvals = await repository.approvalHistory(id);
      return LeaveDetail(request: request, approvals: approvals);
    });

/// Documents waiting for the signed-in approver.
final pendingLeaveApprovalsProvider =
    FutureProvider.autoDispose<List<PendingLeaveApproval>>((ref) {
      return ref.watch(leaveRepositoryProvider).pendingApprovals();
    });

/// Documents the signed-in approver has already processed.
final decidedLeaveApprovalsProvider =
    FutureProvider.autoDispose<List<LeaveApproval>>((ref) {
      return ref.watch(leaveRepositoryProvider).decidedHistory();
    });

/// Approval role shown on the decision page.
///
/// The middleware does not return a role, so the accounts that are part of the
/// leave approval chain are listed here until the backend exposes one.
enum ApproverRole { atasan, hr }

/// Accounts that can approve leave, mapped to their place in the chain.
///
/// `syahono` is level 1, `sambal` level 2 and `haras` level 3 (HR). The queue
/// itself still comes from the backend; this map only decides whether the
/// dashboard shows the **Persetujuan** tile and which note label to use.
const Map<String, ApproverRole> approverAccounts = {
  'syahono@exmp.com': ApproverRole.atasan,
  'sambal@exmp.com': ApproverRole.atasan,
  'haras@exmp.com': ApproverRole.hr,
  'haras@test.com': ApproverRole.hr,
};

/// usernames used when the session has no email claim.
const Set<String> _approverUsernames = {'syahono', 'sambal', 'haras'};

/// Whether [session] belongs to one of the configured approver accounts.
///
/// Email wins; the username and its local part are checked as a fallback so a
/// token without an `email` claim still matches `haras`, `syahono` or `sambal`.
bool isApproverAccount(AuthSession? session) {
  final email = session?.email?.trim().toLowerCase();
  if (email != null && approverAccounts.containsKey(email)) return true;

  final username = session?.username.trim().toLowerCase();
  if (username == null || username.isEmpty) return false;
  if (approverAccounts.containsKey(username)) return true;
  return _approverUsernames.contains(username.split('@').first);
}

/// The role for [email], defaulting to a regular supervisor.
ApproverRole approverRoleFor(String? email) {
  final key = email?.trim().toLowerCase();
  return approverAccounts[key] ?? ApproverRole.atasan;
}

/// Role of the signed-in approver, used for the `Catatan atasan`/`Catatan HR`
/// label on the decision page.
final approverRoleProvider = Provider<ApproverRole>((ref) {
  final session = ref.watch(currentSessionProvider);
  return approverRoleFor(session?.email ?? session?.username);
});

/// Whether the signed-in user can approve leave requests.
///
/// The three configured accounts match immediately, even with an empty queue,
/// because the backend chain is still being rolled out. Everyone else is
/// inferred from the approval data as before: a user with pending or already
/// processed documents has subordinates. Network errors fall back to `false`
/// so the dashboard never blocks.
final isApproverProvider = FutureProvider<bool>((ref) async {
  // Recompute for each signed-in user, while reusing the result in-session.
  final session = ref.watch(currentSessionProvider);
  if (session == null) return false;
  if (isApproverAccount(session)) return true;

  final repository = ref.watch(leaveRepositoryProvider);
  try {
    final pending = await repository.pendingApprovals();
    if (pending.isNotEmpty) return true;
    final history = await repository.decidedHistory();
    return history.isNotEmpty;
  } on Object {
    return false;
  }
});
