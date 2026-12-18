import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../domain/entities/purchase_order.dart';
import '../../procurement_providers.dart';
import '../widgets/procurement_widgets.dart';

/// Read-only list of purchase orders managed in ESI ERP.
class PurchaseOrderPage extends ConsumerStatefulWidget {
  const PurchaseOrderPage({super.key});

  @override
  ConsumerState<PurchaseOrderPage> createState() => _PurchaseOrderPageState();
}

class _PurchaseOrderPageState extends ConsumerState<PurchaseOrderPage> {
  final TextEditingController _search = TextEditingController();

  PurchaseOrderStatusFilter _status = PurchaseOrderStatusFilter.all;
  DateTime? _month;
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final orders = ref.watch(purchaseOrdersProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(
          children: [
            AppPageHeader(
              title: AppStrings.purchaseOrderPageTitle,
              subtitle: AppStrings.purchaseOrderPageSubtitle,
              topInset: topInset,
              titleSize: 22,
              subtitleIndent: false,
              onBack: () => _back(context),
            ),
            Expanded(
              child: SafeArea(
                top: false,
                child: orders.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(color: AppPalette.accent),
                  ),
                  error: (error, _) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            error.toString(),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppPalette.muted,
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextButton(
                            onPressed: () =>
                                ref.invalidate(purchaseOrdersProvider),
                            child: const Text(AppStrings.tryAgain),
                          ),
                        ],
                      ),
                    ),
                  ),
                  data: _buildList,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(List<PurchaseOrder> rows) {
    final month =
        _month ??
        (rows.isEmpty
            ? DateTime(DateTime.now().year, DateTime.now().month)
            : DateTime(rows.first.orderDate.year, rows.first.orderDate.month));
    final query = _query.trim().toLowerCase();
    final visible = [
      for (final row in rows)
        if (row.orderDate.year == month.year &&
            row.orderDate.month == month.month &&
            (_status.status == null || row.status == _status.status) &&
            (query.isEmpty ||
                row.number.toLowerCase().contains(query) ||
                row.vendor.toLowerCase().contains(query)))
          row,
    ];

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      children: [
        PurchaseSearchInput(
          controller: _search,
          hint: AppStrings.purchaseOrderSearchHint,
          onChanged: (value) => setState(() => _query = value),
        ),
        const SizedBox(height: 18),
        PurchaseFilterBar<PurchaseOrderStatusFilter>(
          status: _status,
          statusValues: PurchaseOrderStatusFilter.values,
          statusLabel: (value) => value.label,
          month: month,
          onStatusChanged: (status) => setState(() => _status = status),
          onMonthChanged: (picked) => setState(() => _month = picked),
        ),
        const SizedBox(height: 18),
        const PurchaseReadOnlyBox(
          message: AppStrings.purchaseOrderReadOnlyListNote,
        ),
        const SizedBox(height: 18),
        if (visible.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 36),
            child: Text(
              AppStrings.purchaseOrderEmpty,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppPalette.muted),
            ),
          )
        else
          for (var index = 0; index < visible.length; index++) ...[
            if (index > 0) const SizedBox(height: 12),
            PurchaseOrderCard(
              order: visible[index],
              onTap: () => context.push(
                Routes.purchaseOrderDetailPath(visible[index].id),
              ),
            ),
          ],
      ],
    );
  }

  static void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.more);
    }
  }
}
