import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/network/api_client.dart';
import '../../core/runtime/app_runtime.dart';
import '../../core/services/attachment_downloader.dart';
import '../auth/presentation/state/auth_controller.dart';
import 'data/datasources/approval_remote_datasource.dart';
import 'data/repositories/approval_repository_impl.dart';
import 'domain/entities/approval_history_entry.dart';
import 'domain/entities/pending_attendance_approval.dart';
import 'domain/entities/pending_overtime_approval.dart';
import 'domain/repositories/approval_repository.dart';

/// Client for the middleware host.
final approvalApiDioProvider = Provider<Dio>((ref) {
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

final approvalRemoteDataSourceProvider = Provider<ApprovalRemoteDataSource>(
  (ref) => ApprovalRemoteDataSource(dio: ref.watch(approvalApiDioProvider)),
);

final approvalRepositoryProvider = Provider<ApprovalRepository>(
  (ref) => ApprovalRepositoryImpl(
    remote: ref.watch(approvalRemoteDataSourceProvider),
  ),
);

final approvalAttachmentDownloaderProvider = Provider<AttachmentDownloader>(
  (ref) => AttachmentDownloader(
    dio: ref.watch(approvalApiDioProvider),
    notifications: ref.watch(localNotificationServiceProvider),
    history: ref.watch(downloadHistoryProvider),
  ),
);

/// Overtime documents waiting for the signed-in approver.
final pendingOvertimeApprovalsProvider =
    FutureProvider.autoDispose<List<PendingOvertimeApproval>>((ref) {
      return ref.watch(approvalRepositoryProvider).pendingOvertime();
    });

/// Manual-attendance documents waiting for the signed-in approver.
final pendingAttendanceApprovalsProvider =
    FutureProvider.autoDispose<List<PendingAttendanceApproval>>((ref) {
      return ref.watch(approvalRepositoryProvider).pendingAttendance();
    });

/// Documents the signed-in approver has already processed.
final approvalHistoryProvider =
    FutureProvider.autoDispose<List<ApprovalHistoryEntry>>((ref) {
      return ref.watch(approvalRepositoryProvider).history();
    });

/// Manual-attendance detail plus its approval chain.
class AttendanceApprovalDetail {
  const AttendanceApprovalDetail({
    required this.request,
    required this.approvals,
  });

  final AttendanceRequest request;
  final List<ApprovalStep> approvals;
}

final attendanceApprovalDetailProvider = FutureProvider.autoDispose
    .family<AttendanceApprovalDetail, String>((ref, id) async {
      final repository = ref.watch(approvalRepositoryProvider);
      final request = await repository.attendanceDetail(id);
      final approvals = await repository.attendanceApprovalHistory(id);
      return AttendanceApprovalDetail(request: request, approvals: approvals);
    });
