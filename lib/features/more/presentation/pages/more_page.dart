import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../attendance/attendance_providers.dart';

const Color _moreBlue = Color(0xFF0D6EFD);
const Color _moreInk = Color(0xFF0F172A);
const Color _moreMuted = Color(0xFF64748B);

class _MoreModule {
  const _MoreModule(this.label, this.icon, {this.route});

  final String label;
  final IconData icon;

  /// Destination when the module exists. Null modules show the coming-soon
  /// message until their backend screen is available.
  final String? route;
}

final List<_MoreModule> _favorites = [
  const _MoreModule(
    AppStrings.leaveRequest,
    Icons.how_to_reg_rounded,
    route: Routes.leaveRequest,
  ),
  const _MoreModule(
    AppStrings.salarySlip,
    Icons.assignment_rounded,
    route: Routes.payslip,
  ),
  const _MoreModule(AppStrings.moreCustomer, Icons.groups_rounded),
  const _MoreModule(
    AppStrings.morePurchaseRequest,
    Icons.receipt_long_rounded,
    route: Routes.purchaseRequest,
  ),
];

const List<_MoreModule> _humanResources = [
  _MoreModule(
    AppStrings.morePresensi,
    Icons.face_retouching_natural_rounded,
    route: Routes.clockIn,
  ),
  _MoreModule(
    AppStrings.leaveRequest,
    Icons.how_to_reg_rounded,
    route: Routes.leaveRequest,
  ),
  _MoreModule(
    AppStrings.salarySlip,
    Icons.assignment_rounded,
    route: Routes.payslip,
  ),
  _MoreModule(
    AppStrings.overtime,
    Icons.access_time_filled_rounded,
    route: Routes.overtime,
  ),
  _MoreModule(
    AppStrings.activity,
    Icons.assignment_turned_in_rounded,
    route: Routes.activity,
  ),
  _MoreModule(
    AppStrings.manualAttendance,
    Icons.edit_note_rounded,
    route: Routes.attendance,
  ),
  _MoreModule(
    AppStrings.announcements,
    Icons.campaign_rounded,
    route: Routes.announcements,
  ),
  _MoreModule(AppStrings.calendar, Icons.calendar_month_rounded),
  _MoreModule(
    AppStrings.approvalMenu,
    Icons.fact_check_rounded,
    route: Routes.approvals,
  ),
  _MoreModule(
    AppStrings.moreMedicalClaim,
    Icons.medical_services_rounded,
    route: Routes.medicalClaim,
  ),
  _MoreModule(
    AppStrings.moreReimbursementClaim,
    Icons.request_quote_rounded,
    route: Routes.reimbursement,
  ),
];

const List<_MoreModule> _sales = [
  _MoreModule(
    AppStrings.opportunity,
    Icons.trending_up_rounded,
    route: Routes.opportunity,
  ),
  _MoreModule(AppStrings.moreCustomer, Icons.groups_rounded),
  _MoreModule(AppStrings.moreLeads, Icons.track_changes_rounded),
  _MoreModule(AppStrings.moreQuotation, Icons.description_rounded),
  _MoreModule(AppStrings.moreSalesOrder, Icons.shopping_cart_rounded),
];

const List<_MoreModule> _procurement = [
  _MoreModule(
    AppStrings.morePurchaseRequest,
    Icons.receipt_long_rounded,
    route: Routes.purchaseRequest,
  ),
  _MoreModule(
    AppStrings.morePurchaseOrder,
    Icons.shopping_bag_rounded,
    route: Routes.purchaseOrder,
  ),
  _MoreModule(AppStrings.moreSupplier, Icons.store_rounded),
  _MoreModule(AppStrings.moreGoodsReceipt, Icons.inventory_2_rounded),
];

const List<_MoreModule> _finance = [
  _MoreModule(AppStrings.moreInvoice, Icons.receipt_long_rounded),
  _MoreModule(AppStrings.moreReimbursementPayment, Icons.payments_rounded),
  _MoreModule(AppStrings.moreMedicalPayment, Icons.medical_services_rounded),
  _MoreModule(AppStrings.moreFinancialReport, Icons.bar_chart_rounded),
];

const List<_MoreModule> _inventory = [
  _MoreModule(AppStrings.moreStock, Icons.inventory_2_rounded),
  _MoreModule(AppStrings.moreStockTransfer, Icons.swap_horiz_rounded),
  _MoreModule(AppStrings.moreStockOpname, Icons.fact_check_rounded),
  _MoreModule(AppStrings.moreWarehouse, Icons.warehouse_rounded),
];

/// All-module hub opened from the dashboard's Lainnya quick action.
class MorePage extends ConsumerWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topInset = MediaQuery.paddingOf(context).top;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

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
            _MoreHeader(
              topInset: topInset,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(16, 16, 16, bottomInset + 24),
                child: Column(
                  children: [
                    _MoreSection(
                      title: AppStrings.moreFavorites,
                      modules: _favorites,
                      onTap: (module) => unawaited(_open(context, ref, module)),
                    ),
                    const SizedBox(height: 14),
                    _MoreSection(
                      title: AppStrings.moreHumanResources,
                      modules: _humanResources,
                      onTap: (module) => unawaited(_open(context, ref, module)),
                    ),
                    const SizedBox(height: 14),
                    _MoreSection(
                      title: AppStrings.moreSales,
                      modules: _sales,
                      onTap: (module) => unawaited(_open(context, ref, module)),
                    ),
                    const SizedBox(height: 14),
                    _MoreSection(
                      title: AppStrings.moreProcurement,
                      modules: _procurement,
                      onTap: (module) => unawaited(_open(context, ref, module)),
                    ),
                    const SizedBox(height: 14),
                    _MoreSection(
                      title: AppStrings.moreFinance,
                      modules: _finance,
                      onTap: (module) => unawaited(_open(context, ref, module)),
                    ),
                    const SizedBox(height: 14),
                    _MoreSection(
                      title: AppStrings.moreInventory,
                      modules: _inventory,
                      onTap: (module) => unawaited(_open(context, ref, module)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    _MoreModule module,
  ) async {
    final route = module.route;
    if (route == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text(AppStrings.featureComingSoon)),
        );
      return;
    }

    // Presensi opens the clock-in page. Check today's record first so a
    // completed clock-in only shows a snackbar on Lainnya.
    if (route == Routes.clockIn || route == Routes.clock) {
      try {
        final today = await ref.read(attendanceRepositoryProvider).today();
        if (!context.mounted) return;
        if (today?.hasClockIn ?? false) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              const SnackBar(content: Text(AppStrings.clockAlreadyIn)),
            );
          return;
        }
      } on Object {
        // A status failure must not block a valid attendance attempt.
      }
      if (!context.mounted) return;
    }

    unawaited(context.push(route));
  }
}

class _MoreHeader extends StatelessWidget {
  const _MoreHeader({required this.topInset, required this.onBack});

  final double topInset;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: _moreBlue,
      padding: EdgeInsets.fromLTRB(8, topInset + 8, 16, 16),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            tooltip: AppStrings.cancel,
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Colors.white,
              size: 19,
            ),
          ),
          const SizedBox(width: 2),
          const Text(
            AppStrings.morePageTitle,
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _MoreSection extends StatelessWidget {
  const _MoreSection({
    required this.title,
    required this.modules,
    required this.onTap,
  });

  final String title;
  final List<_MoreModule> modules;
  final ValueChanged<_MoreModule> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppPalette.cardBorder),
        boxShadow: AppPalette.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: _moreInk,
            ),
          ),
          const SizedBox(height: 14),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: modules.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              crossAxisSpacing: 8,
              mainAxisSpacing: 16,
              mainAxisExtent: 92,
            ),
            itemBuilder: (context, index) {
              final module = modules[index];
              return _MoreTile(module: module, onTap: () => onTap(module));
            },
          ),
        ],
      ),
    );
  }
}

class _MoreTile extends StatelessWidget {
  const _MoreTile({required this.module, required this.onTap});

  final _MoreModule module;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: AppPalette.iconTile,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(module.icon, size: 24, color: AppPalette.accent),
          ),
          const SizedBox(height: 8),
          Text(
            module.label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              height: 1.25,
              fontWeight: FontWeight.w500,
              color: _moreMuted,
            ),
          ),
        ],
      ),
    );
  }
}
