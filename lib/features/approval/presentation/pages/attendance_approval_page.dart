import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/error/error_mapper.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../../auth/presentation/state/auth_controller.dart';
import '../../../leave/domain/entities/leave_request.dart';
import '../../../leave/presentation/widgets/leave_widgets.dart';
import '../../approval_providers.dart';
import '../../domain/entities/approval_history_entry.dart';
import '../../domain/entities/pending_attendance_approval.dart';
import '../widgets/approval_widgets.dart';
import 'approval_detail_args.dart';

/// Manual-attendance documents waiting for the signed-in approver, with a
/// processed history tab.
class AttendanceApprovalPage extends ConsumerStatefulWidget {
  const AttendanceApprovalPage({
    this.initialTab = ApprovalTab.pending,
    super.key,
  });

  final ApprovalTab initialTab;

  @override
  ConsumerState<AttendanceApprovalPage> createState() =>
      _AttendanceApprovalPageState();
}

class _AttendanceApprovalPageState
    extends ConsumerState<AttendanceApprovalPage> {
  late ApprovalTab _tab = widget.initialTab;
  LeaveStatusFilter _status = LeaveStatusFilter.all;
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  Future<void> _refresh() async {
    ref.invalidate(pendingAttendanceApprovalsProvider);
    ref.invalidate(approvalHistoryProvider);
    await Future.wait([
      ref.read(pendingAttendanceApprovalsProvider.future),
      ref.read(approvalHistoryProvider.future),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final pending = ref.watch(pendingAttendanceApprovalsProvider);
    final history = ref.watch(approvalHistoryProvider);
    final pendingCount = pending.value?.length ?? 0;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppPalette.page,
        body: Column(
          children: [
            AppPageHeader(
              title: AppStrings.approvalAttendanceTitle,
              subtitle: AppStrings.approvalAttendanceSubtitle,
              topInset: topInset,
              titleSize: 22,
              subtitleIndent: false,
              onBack: () => _back(context),
            ),
            Expanded(
              child: SafeArea(
                top: false,
                child: RefreshIndicator(
                  color: AppPalette.accent,
                  backgroundColor: Colors.white,
                  onRefresh: _refresh,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
                    children: [
                      ApprovalTabs(
                        tab: _tab,
                        pendingCount: pending.hasValue ? pendingCount : null,
                        onChanged: (tab) => setState(() => _tab = tab),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _tab == ApprovalTab.pending
                                  ? AppStrings.approvalAttendancePendingSection
                                  : AppStrings.approvalAttendanceHistorySection,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppPalette.ink,
                              ),
                            ),
                          ),
                          const Text(
                            AppStrings.approvalsLatest,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppPalette.faint,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      LeaveFilterBar(
                        status: _status,
                        month: _month,
                        onStatusChanged: (status) =>
                            setState(() => _status = status),
                        onMonthChanged: (month) =>
                            setState(() => _month = month),
                      ),
                      const SizedBox(height: 16),
                      if (_tab == ApprovalTab.pending)
                        ..._pendingRows(pending)
                      else
                        ..._historyRows(history),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _pendingRows(
    AsyncValue<List<PendingAttendanceApproval>> pending,
  ) {
    return pending.when(
      loading: () => const [ApprovalLoading()],
      error: (error, _) => [
        ApprovalError(
          message: failureMessage(error),
          onRetry: () => ref.invalidate(pendingAttendanceApprovalsProvider),
        ),
      ],
      data: (items) {
        final rows = items.where(_matchesPending).toList()
          ..sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
        if (rows.isEmpty) {
          return const [ApprovalEmpty(AppStrings.approvalAttendanceEmpty)];
        }
        return [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            AttendanceApprovalCard(
              requesterName: rows[i].requesterName,
              jamMasuk: rows[i].jamMasuk,
              jamKeluar: rows[i].jamKeluar,
              submittedAt: rows[i].submittedAt,
              onTap: () => context.push(
                Routes.approvalAttendanceDetailPath(rows[i].documentId),
                extra: AttendanceApprovalDetailArgs(preview: rows[i]),
              ),
            ),
          ],
        ];
      },
    );
  }

  List<Widget> _historyRows(AsyncValue<List<ApprovalHistoryEntry>> history) {
    return history.when(
      loading: () => const [ApprovalLoading()],
      error: (error, _) => [
        ApprovalError(
          message: failureMessage(error),
          onRetry: () => ref.invalidate(approvalHistoryProvider),
        ),
      ],
      data: (items) {
        final rows = items
            .where(
              (entry) =>
                  entry.documentType == ApprovalDocumentType.attendance &&
                  _matchesHistory(entry),
            )
            .toList();
        if (rows.isEmpty) {
          return const [
            ApprovalEmpty(AppStrings.approvalAttendanceHistoryEmpty),
          ];
        }
        final selfName = ref.watch(currentSessionProvider)?.displayName;
        return [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            ApprovalHistoryCard(
              entry: rows[i],
              documentLabel: AppStrings.approvalAttendanceHistoryLabel,
              selfName: selfName,
              onTap: rows[i].documentId.isEmpty
                  ? null
                  : () => context.push(
                      Routes.approvalAttendanceDetailPath(rows[i].documentId),
                      extra: const AttendanceApprovalDetailArgs(readOnly: true),
                    ),
            ),
          ],
        ];
      },
    );
  }

  bool _matchesPending(PendingAttendanceApproval item) {
    final status = _status.status;
    if (status != null && status != LeaveStatus.pending) return false;
    return item.submittedAt.year == _month.year &&
        item.submittedAt.month == _month.month;
  }

  bool _matchesHistory(ApprovalHistoryEntry entry) {
    final status = _status.status;
    if (status != null && entry.status != status) return false;
    final decidedAt = entry.decidedAt;
    if (decidedAt == null) return false;
    return decidedAt.year == _month.year && decidedAt.month == _month.month;
  }

  static void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.approvals);
    }
  }
}
