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

/// Read-only detail of one purchase order from ESI ERP.
class PurchaseOrderDetailPage extends ConsumerWidget {
  const PurchaseOrderDetailPage({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topInset = MediaQuery.paddingOf(context).top;
    final detail = ref.watch(purchaseOrderDetailProvider(id));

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
              title: AppStrings.purchaseOrderDetailTitle,
              subtitle: AppStrings.purchaseOrderDetailSubtitle,
              topInset: topInset,
              titleSize: 22,
              subtitleIndent: false,
              onBack: () => _back(context),
            ),
            Expanded(
              child: SafeArea(
                top: false,
                child: detail.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(color: AppPalette.accent),
                  ),
                  error: (error, _) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        error.toString(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppPalette.muted,
                        ),
                      ),
                    ),
                  ),
                  data: (order) => order == null
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Text(
                              AppStrings.purchaseOrderNotFound,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: AppPalette.muted,
                              ),
                            ),
                          ),
                        )
                      : _OrderDetailBody(order: order),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.purchaseOrder);
    }
  }
}

class _OrderDetailBody extends StatelessWidget {
  const _OrderDetailBody({required this.order});

  final PurchaseOrder order;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppPalette.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      order.number,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppPalette.muted,
                      ),
                    ),
                  ),
                  PurchaseStatusPill(
                    label: order.status.label,
                    background: order.status.background,
                    foreground: order.status.foreground,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                order.vendor,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: AppPalette.ink,
                ),
              ),
              const SizedBox(height: 14),
              const Divider(height: 1, color: Color(0xFFEFF3F9)),
              const SizedBox(height: 14),
              const Text(
                AppStrings.purchaseSectionMain,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppPalette.ink,
                ),
              ),
              const SizedBox(height: 12),
              PurchaseInfoRow(
                label: AppStrings.purchaseDocumentNumberLabel,
                value: order.number,
              ),
              const SizedBox(height: 11),
              PurchaseInfoRow(
                label: AppStrings.purchaseOrderDateLabel,
                value: AppStrings.formatDate(order.orderDate),
              ),
              const SizedBox(height: 11),
              PurchaseInfoRow(
                label: AppStrings.purchaseVendorLabel,
                value: order.vendor,
              ),
              const SizedBox(height: 11),
              PurchaseInfoRow(
                label: AppStrings.purchaseDeliveryDateLabel,
                value: AppStrings.formatDate(order.deliveryDate),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        PurchaseSectionHeader(
          title: AppStrings.purchaseOrderItemsSection,
          trailing: AppStrings.purchaseProductCount(order.productCount),
        ),
        const SizedBox(height: 10),
        _OrderItemTable(items: order.items),
        const SizedBox(height: 16),
        const PurchaseReadOnlyBox(
          message: AppStrings.purchaseOrderReadOnlyDetailNote,
        ),
      ],
    );
  }
}

class _OrderItemTable extends StatelessWidget {
  const _OrderItemTable({required this.items});

  final List<PurchaseOrderItem> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppPalette.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            color: const Color(0xFFF8FAFC),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: const Row(
              children: [
                SizedBox(
                  width: 40,
                  child: Text(
                    AppStrings.purchaseOrderLineLabel,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: AppPalette.muted,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    AppStrings.purchaseProductLabel,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: AppPalette.muted,
                    ),
                  ),
                ),
                Text(
                  AppStrings.purchaseQuantityLabel,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: AppPalette.muted,
                  ),
                ),
              ],
            ),
          ),
          for (var index = 0; index < items.length; index++) ...[
            const Divider(height: 1, color: Color(0xFFEFF3F9)),
            Container(
              color: index.isOdd ? const Color(0xFFFAFCFF) : Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
              child: Row(
                children: [
                  SizedBox(
                    width: 40,
                    child: Text(
                      '${items[index].lineNumber}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppPalette.ink,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      items[index].productName,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppPalette.ink,
                      ),
                    ),
                  ),
                  Text(
                    '${items[index].quantity}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppPalette.ink,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
