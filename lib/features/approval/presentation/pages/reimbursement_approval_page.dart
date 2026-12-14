import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../../../core/widgets/month_year_picker.dart';
import '../../../auth/presentation/state/auth_controller.dart';
import '../../../medical_claim/domain/entities/medical_claim.dart';
import '../../../medical_claim/presentation/widgets/medical_claim_widgets.dart';
import '../../../reimbursement/domain/entities/reimbursement_claim.dart';
import '../../../reimbursement/reimbursement_providers.dart';
import '../../local_claim_approver.dart';
import '../widgets/approval_widgets.dart';

/// Reimbursement-claim queue for the local HR approver.
class ReimbursementApprovalPage extends ConsumerStatefulWidget {
  const ReimbursementApprovalPage({super.key});

  @override
  ConsumerState<ReimbursementApprovalPage> createState() =>
      _ReimbursementApprovalPageState();
}

class _ReimbursementApprovalPageState
    extends ConsumerState<ReimbursementApprovalPage> {
  ApprovalTab _tab = ApprovalTab.pending;
  MedicalClaimStatus? _status;
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final claimsAsync = ref.watch(reimbursementClaimsProvider);
    final isApprover = isLocalClaimApprover(ref.watch(currentSessionProvider));
    final claims = isApprover
        ? (claimsAsync.value ?? const <ReimbursementClaim>[])
        : const <ReimbursementClaim>[];
    final pendingCount = claims.where((claim) => claim.status.isWaiting).length;
    final visible = _filtered(claims);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: AppPalette.page,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppPalette.page,
        body: Column(
          children: [
            AppPageHeader(
              title: AppStrings.approvalReimbursementTitle,
              subtitle: AppStrings.approvalReimbursementSubtitle,
              topInset: topInset,
              titleSize: 22,
              subtitleIndent: false,
              onBack: () => _back(context),
            ),
            Expanded(
              child: SafeArea(
                top: false,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
                  children: [
                    ApprovalTabs(
                      tab: _tab,
                      pendingCount: claimsAsync.hasValue ? pendingCount : null,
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
                    MedicalClaimFilterBar(
                      status: _status,
                      month: _month,
                      onStatusChanged: (value) =>
                          setState(() => _status = value),
                      onMonthTap: _pickMonth,
                    ),
                    const SizedBox(height: 16),
                    if (claimsAsync.isLoading)
                      const ApprovalLoading()
                    else if (claimsAsync.hasError)
                      ApprovalError(
                        message: AppStrings.reimbursementLoadFailed,
                        onRetry: () =>
                            ref.invalidate(reimbursementClaimsProvider),
                      )
                    else if (visible.isEmpty)
                      ApprovalEmpty(
                        _tab == ApprovalTab.pending
                            ? AppStrings.approvalReimbursementEmpty
                            : AppStrings.approvalReimbursementHistoryEmpty,
                      )
                    else
                      for (var i = 0; i < visible.length; i++) ...[
                        if (i > 0) const SizedBox(height: 12),
                        ApprovalQueueCard(
                          requesterName: visible[i].employeeName,
                          subtitle: visible[i].title,
                          detail: AppStrings.formatRupiah(visible[i].amount),
                          submittedAt: visible[i].submittedAt,
                          onTap: () => context.push(
                            Routes.approvalReimbursementDetailPath(
                              visible[i].id,
                            ),
                          ),
                        ),
                      ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<ReimbursementClaim> _filtered(List<ReimbursementClaim> claims) {
    final rows = claims.where((claim) {
      final waiting = claim.status.isWaiting;
      if (_tab == ApprovalTab.pending ? !waiting : waiting) return false;

      final status = _status;
      if (status != null && claim.status != status) return false;
      return claim.submittedAt.year == _month.year &&
          claim.submittedAt.month == _month.month;
    }).toList();

    rows.sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
    return rows;
  }

  Future<void> _pickMonth() async {
    final picked = await showMonthYearPicker(context: context, initial: _month);
    if (!mounted || picked == null) return;
    setState(() {
      _month = DateTime(picked.year, picked.month);
      _status = null;
    });
  }

  static void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.approvals);
    }
  }
}
