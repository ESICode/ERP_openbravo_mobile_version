import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../../profile/presentation/state/profile_controller.dart';
import '../../domain/entities/purchase_request.dart';
import '../../domain/repositories/procurement_repository.dart';
import '../../procurement_providers.dart';
import '../widgets/procurement_widgets.dart';

class _ProductRow {
  _ProductRow({this.product, String quantity = ''})
    : quantity = TextEditingController(text: quantity);

  PurchaseProduct? product;
  final TextEditingController quantity;
  bool productError = false;
  bool quantityError = false;

  void dispose() => quantity.dispose();
}

/// Form for creating or editing a local Purchase Request.
class PurchaseRequestFormPage extends ConsumerStatefulWidget {
  const PurchaseRequestFormPage({this.initialRequest, super.key});

  final PurchaseRequest? initialRequest;

  @override
  ConsumerState<PurchaseRequestFormPage> createState() =>
      _PurchaseRequestFormPageState();
}

class _PurchaseRequestFormPageState
    extends ConsumerState<PurchaseRequestFormPage> {
  final TextEditingController _description = TextEditingController();
  late final TextEditingController _document;
  final TextEditingController _requester = TextEditingController();
  final List<_ProductRow> _rows = [];

  DateTime? _neededDate;
  bool _dateError = false;
  bool _saving = false;

  bool get _isEditing => widget.initialRequest != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.initialRequest;
    _document = TextEditingController(text: existing?.number ?? '');
    if (existing != null) {
      _description.text = existing.description;
      _neededDate = existing.neededDate;
      for (final item in existing.items) {
        _rows.add(
          _ProductRow(
            product: PurchaseProduct(
              id: item.productId,
              code: item.productCode,
              name: item.productName,
              unit: item.unit,
            ),
            quantity: '${item.quantity}',
          ),
        );
      }
      if (_rows.isEmpty) _rows.add(_ProductRow());
    } else {
      _rows.add(_ProductRow());
      _loadNextNumber();
    }
  }

  Future<void> _loadNextNumber() async {
    try {
      final number = await ref
          .read(purchaseRequestsProvider.notifier)
          .nextNumber();
      if (!mounted) return;
      _document.text = number;
    } on Object {
      if (mounted) _showMessage(AppStrings.unknown);
    }
  }

  @override
  void dispose() {
    _description.dispose();
    _document.dispose();
    _requester.dispose();
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  void _addRow() {
    setState(() => _rows.add(_ProductRow()));
  }

  void _removeRow(_ProductRow row) {
    if (_rows.length <= 1) return;
    setState(() {
      _rows.remove(row);
      row.dispose();
    });
  }

  Future<void> _pickProduct(_ProductRow row) async {
    final picked = await context.push<PurchaseProduct>(
      Routes.purchaseRequestProducts,
      extra: row.product?.id,
    );
    if (picked == null || !mounted) return;
    setState(() {
      row.product = picked;
      row.productError = false;
    });
  }

  Future<void> _pickDate() async {
    final picked = await context.push<DateTime>(
      Routes.purchaseRequestDate,
      extra: _neededDate,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _neededDate = DateUtils.dateOnly(picked);
      _dateError = false;
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();

    final description = _description.text.trim();
    var hasError = false;
    setState(() {
      _dateError = _neededDate == null;
      if (_dateError) hasError = true;
      for (final row in _rows) {
        row.productError = row.product == null;
        final quantity = int.tryParse(row.quantity.text.trim());
        row.quantityError = quantity == null || quantity <= 0;
        if (row.productError || row.quantityError) hasError = true;
      }
    });
    if (hasError) {
      _showMessage(AppStrings.purchaseRequired);
      return;
    }

    final items = <PurchaseRequestItem>[
      for (final row in _rows)
        PurchaseRequestItem(
          productId: row.product!.id,
          productName: row.product!.name,
          productCode: row.product!.code,
          unit: row.product!.unit,
          quantity: int.parse(row.quantity.text.trim()),
        ),
    ];
    final requester =
        (_isEditing && widget.initialRequest!.requester.isNotEmpty)
        ? widget.initialRequest!.requester
        : ref.read(profileFullNameProvider).trim();
    final title = _titleFor(
      existing: widget.initialRequest,
      description: description,
      items: items,
    );
    final input = PurchaseRequestInput(
      title: title,
      description: description,
      requester: requester,
      neededDate: _neededDate!,
      items: items,
    );

    setState(() => _saving = true);
    try {
      final controller = ref.read(purchaseRequestsProvider.notifier);
      final PurchaseRequest saved;
      if (_isEditing) {
        saved = await controller.updateRequest(
          widget.initialRequest!.id,
          input,
        );
      } else {
        saved = await controller.create(input);
      }
      if (!mounted) return;
      _leave(saved);
    } on Object {
      if (mounted) _showMessage(AppStrings.purchaseActionFailed);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  static String _titleFor({
    required PurchaseRequest? existing,
    required String description,
    required List<PurchaseRequestItem> items,
  }) {
    final existingTitle = existing?.title.trim() ?? '';
    if (existingTitle.isNotEmpty) return existingTitle;
    final collapsed = description.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (collapsed.isNotEmpty) return collapsed;
    if (items.isNotEmpty) return items.first.productName;
    return AppStrings.purchaseRequestPageTitle;
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _leave([PurchaseRequest? saved]) {
    if (context.canPop()) {
      context.pop(saved);
    } else {
      context.go(Routes.purchaseRequest);
    }
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final profileName = ref.watch(profileFullNameProvider).trim();
    final requester =
        (_isEditing && widget.initialRequest!.requester.trim().isNotEmpty)
        ? widget.initialRequest!.requester
        : profileName;
    if (_requester.text != requester) _requester.text = requester;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        body: Column(
          children: [
            AppPageHeader(
              title: _isEditing
                  ? AppStrings.purchaseRequestEditTitle
                  : AppStrings.purchaseRequestCreateTitle,
              subtitle: _isEditing
                  ? AppStrings.purchaseRequestEditSubtitle
                  : AppStrings.purchaseRequestCreateSubtitle,
              topInset: topInset,
              subtitleIndent: false,
              onBack: _leave,
            ),
            Expanded(
              child: SafeArea(
                top: false,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  children: [
                    PurchaseFormCard(
                      title: AppStrings.purchaseSectionMain,
                      trailing: const PurchaseStatusPill(
                        label: AppStrings.purchaseStatusDraft,
                        background: Color(0xFFF1F5F9),
                        foreground: AppPalette.muted,
                      ),
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: PurchaseTextField(
                                label: AppStrings.purchaseDocumentNumberLabel,
                                hint: AppStrings.purchaseDocumentNumberLabel,
                                controller: _document,
                                readOnly: true,
                                filled: true,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: PurchaseTextField(
                                label: AppStrings.purchaseRequesterLabel,
                                hint: AppStrings.purchaseRequesterLabel,
                                controller: _requester,
                                readOnly: true,
                                filled: true,
                              ),
                            ),
                          ],
                        ),
                        const Text(
                          AppStrings.purchaseAutoFilledHint,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: AppPalette.faint,
                          ),
                        ),
                        PurchaseTextField(
                          label: AppStrings.purchaseDescriptionLabel,
                          hint: AppStrings.purchaseDescriptionHint,
                          controller: _description,
                          maxLines: 4,
                        ),
                        PurchaseTapField(
                          label: AppStrings.purchaseNeededDateLabel,
                          value: _neededDate == null
                              ? null
                              : AppStrings.formatDateNumeric(_neededDate!),
                          hint: AppStrings.purchaseDatePlaceholder,
                          icon: Icons.calendar_today_rounded,
                          isRequired: true,
                          hasError: _dateError,
                          onTap: _pickDate,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    PurchaseFormCard(
                      title: AppStrings.purchaseSectionRequestedProducts,
                      children: [
                        for (var index = 0; index < _rows.length; index++) ...[
                          if (index > 0) const SizedBox(height: 14),
                          _ProductRowFields(
                            row: _rows[index],
                            canRemove: _rows.length > 1,
                            onPickProduct: () => _pickProduct(_rows[index]),
                            onChangedQuantity: (_) {
                              if (!_rows[index].quantityError) return;
                              setState(
                                () => _rows[index].quantityError = false,
                              );
                            },
                            onRemove: () => _removeRow(_rows[index]),
                          ),
                        ],
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: _addRow,
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(0, 36),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              foregroundColor: AppPalette.accent,
                            ),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text(
                              AppStrings.purchaseAddProduct,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: PurchaseActionBar(
          cancelLabel: AppStrings.cancel,
          confirmLabel: AppStrings.purchaseSaveDraft,
          isSaving: _saving,
          onCancel: _leave,
          onConfirm: _save,
        ),
      ),
    );
  }
}

class _ProductRowFields extends StatelessWidget {
  const _ProductRowFields({
    required this.row,
    required this.canRemove,
    required this.onPickProduct,
    required this.onChangedQuantity,
    required this.onRemove,
  });

  final _ProductRow row;
  final bool canRemove;
  final VoidCallback onPickProduct;
  final ValueChanged<String> onChangedQuantity;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: PurchaseTapField(
            label: AppStrings.purchaseProductLabel,
            value: row.product?.name,
            hint: AppStrings.purchaseProductPickerSelect,
            icon: Icons.search_rounded,
            isRequired: true,
            hasError: row.productError,
            onTap: onPickProduct,
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 74,
          child: PurchaseTextField(
            label: AppStrings.purchaseQuantityLabel,
            hint: '',
            controller: row.quantity,
            isRequired: true,
            hasError: row.quantityError,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: onChangedQuantity,
          ),
        ),
        if (canRemove) ...[
          const SizedBox(width: 2),
          Padding(
            padding: const EdgeInsets.only(top: 22),
            child: SizedBox.square(
              dimension: 32,
              child: IconButton(
                onPressed: onRemove,
                tooltip: AppStrings.purchaseDelete,
                padding: EdgeInsets.zero,
                icon: const Icon(
                  Icons.close_rounded,
                  size: 17,
                  color: AppPalette.faint,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
