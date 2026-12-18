import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/month_year_field.dart';
import '../../../../core/widgets/month_year_picker.dart';
import '../../domain/entities/purchase_order.dart';
import '../../domain/entities/purchase_request.dart';

extension PurchaseRequestStatusX on PurchaseRequestStatus {
  String get label => switch (this) {
    PurchaseRequestStatus.draft => AppStrings.purchaseStatusDraft,
    PurchaseRequestStatus.inProgress => AppStrings.purchaseStatusInProgress,
    PurchaseRequestStatus.completed => AppStrings.purchaseStatusCompleted,
  };

  Color get background => switch (this) {
    PurchaseRequestStatus.draft => const Color(0xFFF1F5F9),
    PurchaseRequestStatus.inProgress => AppPalette.infoSurface,
    PurchaseRequestStatus.completed => const Color(0xFFE3F6F3),
  };

  Color get foreground => switch (this) {
    PurchaseRequestStatus.draft => AppPalette.muted,
    PurchaseRequestStatus.inProgress => AppPalette.accent,
    PurchaseRequestStatus.completed => const Color(0xFF1FA79B),
  };
}

extension PurchaseOrderStatusX on PurchaseOrderStatus {
  String get label => switch (this) {
    PurchaseOrderStatus.inProgress => AppStrings.purchaseStatusInProgress,
    PurchaseOrderStatus.completed => AppStrings.purchaseStatusCompleted,
    PurchaseOrderStatus.cancelled => AppStrings.purchaseStatusCancelled,
  };

  Color get background => switch (this) {
    PurchaseOrderStatus.inProgress => AppPalette.infoSurface,
    PurchaseOrderStatus.completed => const Color(0xFFE3F6F3),
    PurchaseOrderStatus.cancelled => AppPalette.dangerSurface,
  };

  Color get foreground => switch (this) {
    PurchaseOrderStatus.inProgress => AppPalette.accent,
    PurchaseOrderStatus.completed => const Color(0xFF1FA79B),
    PurchaseOrderStatus.cancelled => AppPalette.danger,
  };
}

enum PurchaseRequestStatusFilter { all, draft, inProgress, completed }

extension PurchaseRequestStatusFilterX on PurchaseRequestStatusFilter {
  PurchaseRequestStatus? get status => switch (this) {
    PurchaseRequestStatusFilter.all => null,
    PurchaseRequestStatusFilter.draft => PurchaseRequestStatus.draft,
    PurchaseRequestStatusFilter.inProgress => PurchaseRequestStatus.inProgress,
    PurchaseRequestStatusFilter.completed => PurchaseRequestStatus.completed,
  };

  String get label => switch (this) {
    PurchaseRequestStatusFilter.all => AppStrings.purchaseStatusAll,
    PurchaseRequestStatusFilter.draft => AppStrings.purchaseStatusDraft,
    PurchaseRequestStatusFilter.inProgress =>
      AppStrings.purchaseStatusInProgress,
    PurchaseRequestStatusFilter.completed => AppStrings.purchaseStatusCompleted,
  };
}

enum PurchaseOrderStatusFilter { all, inProgress, completed, cancelled }

extension PurchaseOrderStatusFilterX on PurchaseOrderStatusFilter {
  PurchaseOrderStatus? get status => switch (this) {
    PurchaseOrderStatusFilter.all => null,
    PurchaseOrderStatusFilter.inProgress => PurchaseOrderStatus.inProgress,
    PurchaseOrderStatusFilter.completed => PurchaseOrderStatus.completed,
    PurchaseOrderStatusFilter.cancelled => PurchaseOrderStatus.cancelled,
  };

  String get label => switch (this) {
    PurchaseOrderStatusFilter.all => AppStrings.purchaseStatusAll,
    PurchaseOrderStatusFilter.inProgress => AppStrings.purchaseStatusInProgress,
    PurchaseOrderStatusFilter.completed => AppStrings.purchaseStatusCompleted,
    PurchaseOrderStatusFilter.cancelled => AppStrings.purchaseStatusCancelled,
  };
}

/// Label + value row used in the detail information cards.
class PurchaseInfoRow extends StatelessWidget {
  const PurchaseInfoRow({required this.label, required this.value, super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 126,
          child: Text(
            label,
            style: const TextStyle(fontSize: 12.5, color: AppPalette.muted),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppPalette.ink,
            ),
          ),
        ),
      ],
    );
  }
}

/// Section heading with a right-aligned count label.
class PurchaseSectionHeader extends StatelessWidget {
  const PurchaseSectionHeader({
    required this.title,
    required this.trailing,
    super.key,
  });

  final String title;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppPalette.ink,
            ),
          ),
        ),
        Text(
          trailing,
          style: const TextStyle(fontSize: 11.5, color: AppPalette.muted),
        ),
      ],
    );
  }
}

/// Rounded status pill used on request and order cards/details.
class PurchaseStatusPill extends StatelessWidget {
  const PurchaseStatusPill({
    required this.label,
    required this.background,
    required this.foreground,
    super.key,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: foreground,
        ),
      ),
    );
  }
}

/// Search input at the top of both procurement lists.
class PurchaseSearchInput extends StatelessWidget {
  const PurchaseSearchInput({
    required this.controller,
    required this.hint,
    required this.onChanged,
    super.key,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: const TextStyle(fontSize: 13.5, color: AppPalette.ink),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontSize: 13, color: AppPalette.faint),
        prefixIcon: const Icon(
          Icons.search_rounded,
          size: 20,
          color: AppPalette.muted,
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppPalette.cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppPalette.accent),
        ),
      ),
    );
  }
}

/// Status and period filters shared by the request and order lists.
class PurchaseFilterBar<T> extends StatelessWidget {
  const PurchaseFilterBar({
    required this.status,
    required this.statusValues,
    required this.statusLabel,
    required this.month,
    required this.onStatusChanged,
    required this.onMonthChanged,
    super.key,
  });

  final T status;
  final List<T> statusValues;
  final String Function(T value) statusLabel;
  final DateTime month;
  final ValueChanged<T> onStatusChanged;
  final ValueChanged<DateTime> onMonthChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: _FilterColumn(
            label: AppStrings.purchaseStatusFilter,
            child: PopupMenuButton<T>(
              initialValue: status,
              onSelected: onStatusChanged,
              position: PopupMenuPosition.under,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              itemBuilder: (context) => [
                for (final value in statusValues)
                  PopupMenuItem<T>(
                    value: value,
                    child: Text(statusLabel(value)),
                  ),
              ],
              child: _FilterBox(display: statusLabel(status)),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 5,
          child: _FilterColumn(
            label: AppStrings.purchasePeriodFilter,
            child: MonthYearField(
              month: month,
              onTap: () async {
                final picked = await showMonthYearPicker(
                  context: context,
                  initial: month,
                );
                if (picked != null) onMonthChanged(picked);
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _FilterColumn extends StatelessWidget {
  const _FilterColumn({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: AppPalette.faint,
          ),
        ),
        const SizedBox(height: 7),
        child,
      ],
    );
  }
}

class _FilterBox extends StatelessWidget {
  const _FilterBox({required this.display});

  final String display;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppPalette.fieldBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              display,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppPalette.ink,
              ),
            ),
          ),
          const SizedBox(width: 8),
          const Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 18,
            color: AppPalette.muted,
          ),
        ],
      ),
    );
  }
}

/// One purchase-request card in the history list.
class PurchaseRequestCard extends StatelessWidget {
  const PurchaseRequestCard({
    required this.request,
    required this.onTap,
    super.key,
  });

  final PurchaseRequest request;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppPalette.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    request.number,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                      color: AppPalette.muted,
                    ),
                  ),
                  const Spacer(),
                  PurchaseStatusPill(
                    label: request.status.label,
                    background: request.status.background,
                    foreground: request.status.foreground,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          request.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppPalette.ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          request.requester,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppPalette.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 22,
                    color: AppPalette.faint,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(height: 1, thickness: 1, color: Color(0xFFEFF3F9)),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _CardMeta(
                      label: AppStrings.purchaseNeededDateLabel,
                      value: AppStrings.formatDate(request.neededDate),
                    ),
                  ),
                  Expanded(
                    child: _CardMeta(
                      label: AppStrings.purchaseProductCountLabel,
                      value: AppStrings.purchaseProductCount(
                        request.productCount,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One purchase-order card in the read-only list.
class PurchaseOrderCard extends StatelessWidget {
  const PurchaseOrderCard({
    required this.order,
    required this.onTap,
    super.key,
  });

  final PurchaseOrder order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppPalette.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    order.number,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                      color: AppPalette.muted,
                    ),
                  ),
                  const Spacer(),
                  PurchaseStatusPill(
                    label: order.status.label,
                    background: order.status.background,
                    foreground: order.status.foreground,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order.vendor,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppPalette.ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppStrings.purchaseProductCount(order.productCount),
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppPalette.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 22,
                    color: AppPalette.faint,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(height: 1, thickness: 1, color: Color(0xFFEFF3F9)),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _CardMeta(
                      label: AppStrings.purchaseOrderDateLabel,
                      value: AppStrings.formatDate(order.orderDate),
                    ),
                  ),
                  Expanded(
                    child: _CardMeta(
                      label: AppStrings.purchaseDeliveryDateLabel,
                      value: AppStrings.formatDate(order.deliveryDate),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardMeta extends StatelessWidget {
  const _CardMeta({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10.5, color: AppPalette.muted),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppPalette.ink,
          ),
        ),
      ],
    );
  }
}

/// Light blue "Hanya lihat" notice used on the order list and detail.
class PurchaseReadOnlyBox extends StatelessWidget {
  const PurchaseReadOnlyBox({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F8FC),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            AppStrings.purchaseOrderReadOnly,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppPalette.accent,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            style: const TextStyle(
              fontSize: 11.5,
              height: 1.35,
              color: AppPalette.muted,
            ),
          ),
        ],
      ),
    );
  }
}

/// White form card with a title row, matching the Purchase Request mock.
class PurchaseFormCard extends StatelessWidget {
  const PurchaseFormCard({
    required this.title,
    required this.children,
    this.trailing,
    super.key,
  });

  final String title;
  final Widget? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppPalette.ink,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 16),
          for (var index = 0; index < children.length; index++) ...[
            if (index > 0) const SizedBox(height: 16),
            children[index],
          ],
        ],
      ),
    );
  }
}

/// Field caption with the red asterisk used for required fields.
class PurchaseFieldLabel extends StatelessWidget {
  const PurchaseFieldLabel({
    required this.label,
    this.isRequired = false,
    super.key,
  });

  final String label;
  final bool isRequired;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: AppPalette.ink,
            ),
          ),
        ),
        if (isRequired)
          const Text(
            ' *',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppPalette.danger,
            ),
          ),
      ],
    );
  }
}

/// Bordered text field used by the Purchase Request form.
class PurchaseTextField extends StatelessWidget {
  const PurchaseTextField({
    required this.label,
    required this.hint,
    this.controller,
    this.isRequired = false,
    this.hasError = false,
    this.readOnly = false,
    this.filled = false,
    this.maxLines = 1,
    this.keyboardType,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.sentences,
    this.onChanged,
    super.key,
  });

  final String label;
  final String hint;
  final TextEditingController? controller;
  final bool isRequired;
  final bool hasError;
  final bool readOnly;
  final bool filled;
  final int maxLines;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final multiline = maxLines > 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PurchaseFieldLabel(label: label, isRequired: isRequired),
        const SizedBox(height: 7),
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: 12,
            vertical: multiline ? 8 : 0,
          ),
          decoration: BoxDecoration(
            color: filled ? AppPalette.field : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: hasError ? AppPalette.danger : AppPalette.fieldBorder,
            ),
          ),
          child: TextField(
            controller: controller,
            readOnly: readOnly,
            maxLines: maxLines,
            keyboardType: keyboardType,
            inputFormatters: inputFormatters,
            textCapitalization: textCapitalization,
            onChanged: onChanged,
            style: const TextStyle(fontSize: 13, color: AppPalette.ink),
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              hintText: hint,
              hintStyle: const TextStyle(fontSize: 13, color: AppPalette.faint),
              contentPadding: EdgeInsets.symmetric(
                vertical: multiline ? 4 : 12,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Tappable box for product and date fields.
class PurchaseTapField extends StatelessWidget {
  const PurchaseTapField({
    required this.label,
    required this.value,
    required this.hint,
    required this.onTap,
    required this.icon,
    this.isRequired = false,
    this.hasError = false,
    this.filled = false,
    super.key,
  });

  final String label;
  final String? value;
  final String hint;
  final VoidCallback onTap;
  final IconData icon;
  final bool isRequired;
  final bool hasError;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PurchaseFieldLabel(label: label, isRequired: isRequired),
        const SizedBox(height: 7),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(
                color: filled ? AppPalette.field : Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: hasError ? AppPalette.danger : AppPalette.fieldBorder,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      value ?? hint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: value == null
                            ? AppPalette.faint
                            : AppPalette.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(icon, size: 17, color: AppPalette.muted),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Fixed bottom action bar shared by the forms, pickers and detail pages.
class PurchaseActionBar extends StatelessWidget {
  const PurchaseActionBar({
    required this.cancelLabel,
    required this.confirmLabel,
    required this.onCancel,
    required this.onConfirm,
    this.isSaving = false,
    this.dangerCancel = false,
    this.confirmEnabled = true,
    super.key,
  });

  final String cancelLabel;
  final String confirmLabel;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;
  final bool isSaving;
  final bool dangerCancel;
  final bool confirmEnabled;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + bottomInset),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppPalette.cardBorder)),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: isSaving ? null : onCancel,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 46),
                foregroundColor: dangerCancel
                    ? AppPalette.danger
                    : AppPalette.accent,
                side: BorderSide(
                  color: dangerCancel
                      ? AppPalette.danger.withValues(alpha: 0.4)
                      : AppPalette.fieldBorder,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              child: Text(
                cancelLabel,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton(
              onPressed: (isSaving || !confirmEnabled) ? null : onConfirm,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 46),
                backgroundColor: AppPalette.accent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              child: isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      confirmLabel,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
