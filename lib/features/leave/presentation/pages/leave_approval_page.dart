import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/error/error_mapper.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../../../core/widgets/approval_status_row.dart';
import '../../../approval/presentation/widgets/approval_widgets.dart';
import '../../../auth/presentation/state/auth_controller.dart';
import '../../domain/entities/leave_request.dart';
import '../../domain/entities/pending_leave_approval.dart';
import '../../leave_providers.dart';
import '../widgets/leave_approval_widgets.dart';
import '../widgets/leave_widgets.dart';
import 'approval_detail_args.dart';

/// Documents waiting for the signed-in approver, with a processed-history tab.
class LeaveApprovalPage extends ConsumerStatefulWidget {
  const LeaveApprovalPage({this.initialTab = ApprovalTab.pending, super.key});

  final ApprovalTab initialTab;

  @override
  ConsumerState<LeaveApprovalPage> createState() => _LeaveApprovalPageState();
}

class _LeaveApprovalPageState extends ConsumerState<LeaveApprovalPage> {
  late ApprovalTab _tab = widget.initialTab;
  LeaveStatusFilter _status = LeaveStatusFilter.all;
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  Future<void> _refresh() async {
    ref.invalidate(pendingLeaveApprovalsProvider);
    ref.invalidate(decidedLeaveApprovalsProvider);
    await Future.wait([
      ref.read(pendingLeaveApprovalsProvider.future),
      ref.read(decidedLeaveApprovalsProvider.future),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final pending = ref.watch(pendingLeaveApprovalsProvider);
    final history = ref.watch(decidedLeaveApprovalsProvider);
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
              title: AppStrings.approvalsTitle,
              subtitle: AppStrings.approvalsSubtitle,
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
                      const Row(
                        children: [
                          Expanded(
                            child: Text(
                              AppStrings.approvalsTeamTitle,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppPalette.ink,
                              ),
                            ),
                          ),
                          Text(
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

  List<Widget> _pendingRows(AsyncValue<List<PendingLeaveApproval>> pending) {
    return pending.when(
      loading: () => const [_Loading()],
      error: (error, _) => [
        _ApprovalError(
          message: failureMessage(error),
          onRetry: () => ref.invalidate(pendingLeaveApprovalsProvider),
        ),
      ],
      data: (items) {
        final rows = items.where(_matchesPending).toList()
          ..sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
        if (rows.isEmpty) return const [_Empty(AppStrings.approvalsEmpty)];
        return [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            LeaveApprovalCard(
              approval: rows[i],
              onTap: () => context.push(
                Routes.approvalLeaveDetailPath(rows[i].documentId),
                extra: rows[i],
              ),
            ),
          ],
        ];
      },
    );
  }

  List<Widget> _historyRows(AsyncValue<List<LeaveApproval>> history) {
    return history.when(
      loading: () => const [_Loading()],
      error: (error, _) => [
        _ApprovalError(
          message: failureMessage(error),
          onRetry: () => ref.invalidate(decidedLeaveApprovalsProvider),
        ),
      ],
      data: (items) {
        final rows = items.where(_matchesHistory).toList()
          ..sort((a, b) {
            final left = a.decidedAt;
            final right = b.decidedAt;
            if (left == null && right == null) return 0;
            if (left == null) return 1;
            if (right == null) return -1;
            return right.compareTo(left);
          });
        if (rows.isEmpty) {
          return const [_Empty(AppStrings.approvalsHistoryEmpty)];
        }
        final selfName = ref.watch(currentSessionProvider)?.displayName;
        return [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            _HistoryCard(step: rows[i], selfName: selfName),
          ],
        ];
      },
    );
  }

  bool _matchesPending(PendingLeaveApproval item) {
    final status = _status.status;
    if (status != null && status != LeaveStatus.pending) return false;
    return item.submittedAt.year == _month.year &&
        item.submittedAt.month == _month.month;
  }

  bool _matchesHistory(LeaveApproval step) {
    final status = _status.status;
    if (status != null && step.status != status) return false;
    final decidedAt = step.decidedAt;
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

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.step, this.selfName});

  final LeaveApproval step;

  /// Used when the backend stored a custom note without the
  /// `Disetujui oleh <nama>` prefix.
  final String? selfName;

  bool get _hasParsedName =>
      step.approverName.trim().isNotEmpty &&
      step.approverName != AppStrings.leaveApproverFallback;

  @override
  Widget build(BuildContext context) {
    final documentId = step.documentId;
    final approverName = _hasParsedName
        ? step.approverName
        : (selfName?.trim().isNotEmpty == true
              ? selfName!.trim()
              : step.approverName);

    final content = Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
      child: ApprovalStatusRow(
        icon: step.status.icon,
        statusLabel: step.status.approvalLabel,
        statusColor: step.status.approvalColor,
        statusBackground: step.status.approvalSurface,
        decidedAt: step.decidedAt,
        approverName: approverName,
        note: step.note,
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppPalette.cardBorder),
        boxShadow: AppPalette.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: documentId == null
          ? content
          : Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => context.push(
                  Routes.approvalLeaveDetailPath(documentId),
                  extra: const ApprovalDetailArgs(readOnly: true),
                ),
                child: content,
              ),
            ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 36),
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Center(
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 13, color: AppPalette.muted),
        ),
      ),
    );
  }
}

class _ApprovalError extends StatelessWidget {
  const _ApprovalError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 42,
            color: AppPalette.faint,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppPalette.muted),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: onRetry,
            child: const Text(AppStrings.tryAgain),
          ),
        ],
      ),
    );
  }
}
