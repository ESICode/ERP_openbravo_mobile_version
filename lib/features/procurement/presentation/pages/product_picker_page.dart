import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../domain/entities/purchase_request.dart';
import '../../procurement_providers.dart';
import '../widgets/procurement_widgets.dart';

/// Product master picker opened from the Purchase Request form.
class ProductPickerPage extends ConsumerStatefulWidget {
  const ProductPickerPage({this.initialProductId, super.key});

  final String? initialProductId;

  @override
  ConsumerState<ProductPickerPage> createState() => _ProductPickerPageState();
}

class _ProductPickerPageState extends ConsumerState<ProductPickerPage> {
  final TextEditingController _search = TextEditingController();
  String _query = '';
  String? _selectedId;

  @override
  void initState() {
    super.initState();
    _selectedId = widget.initialProductId;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _select(PurchaseProduct product) {
    setState(() => _selectedId = product.id);
  }

  void _confirm(List<PurchaseProduct> products) {
    for (final product in products) {
      if (product.id == _selectedId) {
        context.pop(product);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final products = ref.watch(purchaseProductsProvider);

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
              title: AppStrings.purchaseProductPickerTitle,
              subtitle: AppStrings.purchaseProductPickerSubtitle,
              topInset: topInset,
              subtitleIndent: false,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: SafeArea(
                top: false,
                child: products.when(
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
                                ref.invalidate(purchaseProductsProvider),
                            child: const Text(AppStrings.tryAgain),
                          ),
                        ],
                      ),
                    ),
                  ),
                  data: (rows) => _buildList(rows),
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: products.when(
          data: (rows) => PurchaseActionBar(
            cancelLabel: AppStrings.cancel,
            confirmLabel: AppStrings.purchaseProductPickerSelect,
            onCancel: () => Navigator.of(context).maybePop(),
            onConfirm: () => _confirm(rows),
            confirmEnabled: _selectedId != null,
          ),
          loading: () => PurchaseActionBar(
            cancelLabel: AppStrings.cancel,
            confirmLabel: AppStrings.purchaseProductPickerSelect,
            onCancel: () => Navigator.of(context).maybePop(),
            onConfirm: () {},
            confirmEnabled: false,
          ),
          error: (_, _) => PurchaseActionBar(
            cancelLabel: AppStrings.cancel,
            confirmLabel: AppStrings.purchaseProductPickerSelect,
            onCancel: () => Navigator.of(context).maybePop(),
            onConfirm: () {},
            confirmEnabled: false,
          ),
        ),
      ),
    );
  }

  Widget _buildList(List<PurchaseProduct> rows) {
    final query = _query.trim().toLowerCase();
    final visible = [
      for (final product in rows)
        if (query.isEmpty ||
            product.name.toLowerCase().contains(query) ||
            product.code.toLowerCase().contains(query))
          product,
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
      children: [
        PurchaseSearchInput(
          controller: _search,
          hint: AppStrings.purchaseProductSearchHint,
          onChanged: (value) => setState(() => _query = value),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            const Expanded(
              child: Text(
                AppStrings.purchaseProductListTitle,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppPalette.ink,
                ),
              ),
            ),
            Text(
              AppStrings.purchaseProductCount(visible.length),
              style: const TextStyle(fontSize: 11.5, color: AppPalette.muted),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (visible.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Text(
              AppStrings.purchaseProductEmpty,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppPalette.muted),
            ),
          )
        else
          for (var index = 0; index < visible.length; index++) ...[
            if (index > 0) const SizedBox(height: 10),
            _ProductOptionCard(
              product: visible[index],
              selected: visible[index].id == _selectedId,
              onTap: () => _select(visible[index]),
            ),
          ],
      ],
    );
  }
}

class _ProductOptionCard extends StatelessWidget {
  const _ProductOptionCard({
    required this.product,
    required this.selected,
    required this.onTap,
  });

  final PurchaseProduct product;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFF2F7FF) : Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppPalette.accent : AppPalette.cardBorder,
              width: selected ? 1.2 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppPalette.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${product.code} · ${product.unit}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppPalette.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 22,
                color: selected ? AppPalette.accent : AppPalette.faint,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
