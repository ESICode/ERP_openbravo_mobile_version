import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../../../core/widgets/month_year_picker.dart';
import '../../domain/entities/medical_claim.dart';
import '../../medical_claim_providers.dart';
import '../state/claim_history_filter.dart';
import '../widgets/medical_claim_widgets.dart';

/// Employee medical-claim summary.
///
/// The module is local-only until the backend exposes its endpoints. Approver
/// queues live in the Persetujuan hub, so this page always shows the balance
/// and the employee's own history.
class MedicalClaimPage extends ConsumerStatefulWidget {
  const MedicalClaimPage({super.key});

  @override
  ConsumerState<MedicalClaimPage> createState() => _MedicalClaimPageState();
}

class _MedicalClaimPageState extends ConsumerState<MedicalClaimPage> {
  bool _hideBalance = false;

  @override
  void initState() {
    super.initState();
    // Start every visit on the current month, even when a filter chosen during
    // an earlier visit is still in the provider.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(medicalClaimFilterProvider.notifier).resetToCurrentMonth();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final claimsAsync = ref.watch(medicalClaimsProvider);
    final filter = ref.watch(medicalClaimFilterProvider);
    final claims = claimsAsync.value ?? const <MedicalClaim>[];
    final visible = _filtered(claims, filter);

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
        floatingActionButton: FloatingActionButton(
          onPressed: _openCreate,
          backgroundColor: AppPalette.accent,
          foregroundColor: Colors.white,
          elevation: 2,
          tooltip: AppStrings.medicalClaimAdd,
          child: const Icon(Icons.add_rounded, size: 28),
        ),
        body: Column(
          children: [
            AppPageHeader(
              title: AppStrings.medicalClaimTitle,
              subtitle: AppStrings.medicalClaimSubtitle,
              topInset: topInset,
              subtitleIndent: false,
              onBack: () => _back(context),
            ),
            Expanded(
              child: SafeArea(
                top: false,
                child: ListView(
                  padding: EdgeInsets.fromLTRB(16, 18, 16, bottomInset + 92),
                  children: [
                    MedicalClaimBalanceCard(
                      amount: ref.watch(medicalClaimBalanceProvider),
                      hidden: _hideBalance,
                      onToggle: () =>
                          setState(() => _hideBalance = !_hideBalance),
                    ),
                    const SizedBox(height: 20),
                    const MedicalClaimSectionTitle(
                      AppStrings.medicalClaimHistoryTitle,
                    ),
                    const SizedBox(height: 14),
                    MedicalClaimFilterBar(
                      status: filter.status,
                      month: filter.month,
                      onStatusChanged: (value) => ref
                          .read(medicalClaimFilterProvider.notifier)
                          .setStatus(value),
                      onMonthTap: _pickMonth,
                    ),
                    const SizedBox(height: 14),
                    if (claimsAsync.hasError)
                      _LoadError(
                        onRetry: () => ref.invalidate(medicalClaimsProvider),
                      )
                    else if (claimsAsync.isLoading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 30),
                        child: Center(
                          child: SizedBox.square(
                            dimension: 24,
                            child: CircularProgressIndicator(strokeWidth: 2.4),
                          ),
                        ),
                      )
                    else if (visible.isEmpty)
                      const MedicalClaimEmptyState()
                    else
                      for (var index = 0; index < visible.length; index++) ...[
                        if (index > 0) const SizedBox(height: 12),
                        MedicalClaimCard(
                          claim: visible[index],
                          onTap: () => _openDetail(visible[index]),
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

  List<MedicalClaim> _filtered(
    List<MedicalClaim> claims,
    ClaimHistoryFilter filter,
  ) {
    final month = DateTime(filter.month.year, filter.month.month);
    final rows = claims.where((claim) {
      if (!claim.isOwn) return false;
      final submitted = DateTime(
        claim.submittedAt.year,
        claim.submittedAt.month,
      );
      if (submitted != month) return false;

      final status = filter.status;
      if (status != null && claim.status != status) return false;
      return true;
    }).toList();

    rows.sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
    return rows;
  }

  Future<void> _pickMonth() async {
    final filter = ref.read(medicalClaimFilterProvider);
    final picked = await showMonthYearPicker(
      context: context,
      initial: filter.month,
    );
    if (!mounted || picked == null) return;
    ref.read(medicalClaimFilterProvider.notifier).setMonth(picked);
  }

  Future<void> _openCreate() async {
    final created = await context.push<MedicalClaim>(Routes.medicalClaimCreate);
    if (!mounted || created == null) return;
    // The list provider is updated in memory by the write-through controller;
    // only the filter needs to switch to the new claim's month/status.
    ref
        .read(medicalClaimFilterProvider.notifier)
        .setMonth(
          DateTime(created.submittedAt.year, created.submittedAt.month),
        );
  }

  void _openDetail(MedicalClaim claim) {
    context.push(Routes.medicalClaimDetailPath(claim.id));
  }

  static void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.dashboard);
    }
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 12),
      child: Column(
        children: [
          const Text(
            AppStrings.medicalClaimLoadFailed,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppPalette.muted),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: onRetry,
            child: const Text(AppStrings.tryAgain),
          ),
        ],
      ),
    );
  }
}
