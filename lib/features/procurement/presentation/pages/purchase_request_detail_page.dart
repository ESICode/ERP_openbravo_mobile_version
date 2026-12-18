import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../domain/entities/purchase_request.dart';
import '../../procurement_providers.dart';
import '../widgets/procurement_widgets.dart';

/// Read-only detail of one purchase request, with edit/delete actions while
/// the request is still a draft.
class PurchaseRequestDetailPage extends ConsumerWidget {
  const PurchaseRequestDetailPage({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topInset = MediaQuery.paddingOf(context).top;
    final detail = ref.watch(purchaseRequestDetailProvider(id));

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
              title: AppStrings.purchaseRequestDetailTitle,
              subtitle: AppStrings.purchaseRequestDetailSubtitle,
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
                  data: (request) => request == null
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Text(
                              AppStrings.purchaseRequestNotFound,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: AppPalette.muted,
                              ),
                            ),
                          ),
                        )
                      : _DetailBody(request: request),
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: detail.value?.status == PurchaseRequestStatus.draft
            ? PurchaseActionBar(
                cancelLabel: AppStrings.purchaseDelete,
                confirmLabel: AppStrings.purchaseEdit,
                dangerCancel: true,
                onCancel: () => _delete(context, ref, detail.value!),
                onConfirm: () => _edit(context, detail.value!),
              )
            : null,
      ),
    );
  }

  Future<void> _edit(BuildContext context, PurchaseRequest request) async {
    final updated = await context.push<PurchaseRequest>(
      Routes.purchaseRequestEditPath(request.id),
      extra: request,
    );
    if (!context.mounted || updated == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text(AppStrings.purchaseRequestUpdated)),
      );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    PurchaseRequest request,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(AppStrings.purchaseRequestDeleteConfirmTitle),
        content: const Text(AppStrings.purchaseRequestDeleteConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              AppStrings.purchaseDelete,
              style: TextStyle(color: AppPalette.danger),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await ref.read(purchaseRequestsProvider.notifier).delete(request.id);
      if (!context.mounted) return;
      context.pop(true);
    } on Object {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text(AppStrings.purchaseActionFailed)),
        );
    }
  }

  static void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.purchaseRequest);
    }
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.request});

  final PurchaseRequest request;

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
                      request.number,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppPalette.muted,
                      ),
                    ),
                  ),
                  PurchaseStatusPill(
                    label: request.status.label,
                    background: request.status.background,
                    foreground: request.status.foreground,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                request.title,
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
                value: request.number,
              ),
              const SizedBox(height: 11),
              PurchaseInfoRow(
                label: AppStrings.purchaseRequesterLabel,
                value: request.requester,
              ),
              const SizedBox(height: 11),
              PurchaseInfoRow(
                label: AppStrings.purchaseNeededDateLabel,
                value: AppStrings.formatDate(request.neededDate),
              ),
              const SizedBox(height: 16),
              const Divider(height: 1, color: Color(0xFFEFF3F9)),
              const SizedBox(height: 14),
              const Text(
                AppStrings.purchaseDescriptionLabel,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppPalette.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                request.description,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: AppPalette.muted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        PurchaseSectionHeader(
          title: AppStrings.purchaseSectionRequestedProducts,
          trailing: AppStrings.purchaseProductCount(request.productCount),
        ),
        const SizedBox(height: 10),
        PurchaseProductTable(
          products: [
            for (final item in request.items)
              (name: item.productName, quantity: '${item.quantity}'),
          ],
        ),
      ],
    );
  }
}

/// Simple two-column table used by the Purchase Request detail mock.
class PurchaseProductTable extends StatelessWidget {
  const PurchaseProductTable({required this.products, super.key});

  final List<({String name, String quantity})> products;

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
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: const Row(
              children: [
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
          for (var index = 0; index < products.length; index++) ...[
            const Divider(height: 1, color: Color(0xFFEFF3F9)),
            Container(
              color: index.isOdd ? const Color(0xFFFAFCFF) : Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      products[index].name,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppPalette.ink,
                      ),
                    ),
                  ),
                  Text(
                    products[index].quantity,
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
