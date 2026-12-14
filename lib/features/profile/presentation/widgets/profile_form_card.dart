import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';

/// White rounded card that groups the profile fields.
class ProfileFormCard extends StatelessWidget {
  const ProfileFormCard({
    required this.fields,
    this.showDividers = true,
    this.fieldSpacing = 0,
    this.padding = EdgeInsets.zero,
    this.footer,
    this.header,
    super.key,
  });

  final List<Widget> fields;
  final bool showDividers;
  final double fieldSpacing;
  final EdgeInsetsGeometry padding;

  /// Optional note rendered inside the card, below the fields.
  final Widget? footer;

  /// Optional title rendered above the first field, inside the card.
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppPalette.cardBorder),
        boxShadow: AppPalette.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Padding(
          padding: padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (header != null) header!,
              for (var i = 0; i < fields.length; i++) ...[
                if ((i > 0 || header != null) && showDividers)
                  const Divider(
                    height: 1,
                    thickness: 1,
                    indent: 18,
                    endIndent: 18,
                    color: AppPalette.cardBorder,
                  ),
                if ((i > 0 || header != null) &&
                    !showDividers &&
                    fieldSpacing > 0)
                  SizedBox(height: fieldSpacing),
                fields[i],
              ],
              if (footer != null) ...[const SizedBox(height: 14), footer!],
            ],
          ),
        ),
      ),
    );
  }
}

/// Editable text row: small label above a borderless or boxed value.
class ProfileTextField extends StatelessWidget {
  const ProfileTextField({
    required this.label,
    required this.controller,
    this.keyboardType,
    this.textInputAction,
    this.maxLines = 1,
    this.minLines,
    this.hasError = false,
    this.onChanged,
    this.hintText,
    this.obscureText = false,
    this.inputFormatters,
    this.trailing,
    this.boxed = false,
    this.errorText,
    this.boxedFill,
    super.key,
  });

  final String label;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final int maxLines;
  final int? minLines;
  final bool hasError;
  final ValueChanged<String>? onChanged;
  final String? hintText;
  final bool obscureText;
  final List<TextInputFormatter>? inputFormatters;
  final Widget? trailing;
  final bool boxed;
  final String? errorText;
  final Color? boxedFill;

  @override
  Widget build(BuildContext context) {
    return _FieldShell(
      label: label,
      hasError: hasError,
      errorText: errorText,
      trailing: trailing,
      boxed: boxed,
      boxedFill: boxedFill,
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        maxLines: maxLines,
        minLines: minLines,
        onChanged: onChanged,
        obscureText: obscureText,
        inputFormatters: inputFormatters,
        style: const TextStyle(
          color: AppPalette.ink,
          fontSize: 15.5,
          fontWeight: FontWeight.w600,
          height: 1.4,
        ),
        decoration: InputDecoration(
          isDense: true,
          hintText: hintText,
          hintStyle: const TextStyle(
            color: AppPalette.faint,
            fontSize: 15.5,
            fontWeight: FontWeight.w500,
            height: 1.4,
          ),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          focusedErrorBorder: InputBorder.none,
          contentPadding: EdgeInsets.zero,
        ),
      ),
    );
  }
}

/// Read-only row that opens a picker or option sheet when tapped.
class ProfileValueField extends StatelessWidget {
  const ProfileValueField({
    required this.label,
    required this.value,
    required this.onTap,
    this.hasError = false,
    this.trailingIcon,
    this.isPlaceholder = false,
    this.boxed = false,
    super.key,
  });

  final String label;
  final String value;
  final VoidCallback onTap;
  final bool hasError;
  final IconData? trailingIcon;
  final bool isPlaceholder;
  final bool boxed;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: _FieldShell(
        label: label,
        hasError: hasError,
        boxed: boxed,
        trailing: trailingIcon == null
            ? null
            : Icon(trailingIcon, size: 20, color: AppPalette.faint),
        child: Text(
          value,
          style: TextStyle(
            color: isPlaceholder ? AppPalette.faint : AppPalette.ink,
            fontSize: 15.5,
            fontWeight: isPlaceholder ? FontWeight.w500 : FontWeight.w600,
            height: 1.4,
          ),
        ),
      ),
    );
  }
}

/// Non-editable field used by HRD-managed data.
///
/// [muted] renders the value in gray, for pages where every field is fixed and
/// the dark ink would still suggest an editable form.
class ProfileReadOnlyField extends StatelessWidget {
  const ProfileReadOnlyField({
    required this.label,
    required this.value,
    this.muted = false,
    super.key,
  });

  final String label;
  final String value;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return _FieldShell(
      label: label,
      hasError: false,
      child: Text(
        value.trim().isEmpty ? AppStrings.unknownValue : value,
        style: TextStyle(
          color: muted ? AppPalette.muted : AppPalette.ink,
          fontSize: 15.5,
          fontWeight: FontWeight.w600,
          height: 1.4,
        ),
      ),
    );
  }
}

class _FieldShell extends StatelessWidget {
  const _FieldShell({
    required this.label,
    required this.child,
    required this.hasError,
    this.errorText,
    this.trailing,
    this.boxed = false,
    this.boxedFill,
  });

  final String label;
  final Widget child;
  final bool hasError;
  final String? errorText;
  final Widget? trailing;
  final bool boxed;
  final Color? boxedFill;

  @override
  Widget build(BuildContext context) {
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: child),
        if (trailing != null) ...[const SizedBox(width: 8), trailing!],
      ],
    );
    final content = boxed
        ? ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 28),
            child: row,
          )
        : row;

    return Padding(
      padding: boxed
          ? EdgeInsets.zero
          : const EdgeInsets.fromLTRB(18, 14, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppPalette.faint,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: boxed ? 8 : 5),
          if (boxed)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
              decoration: BoxDecoration(
                color: boxedFill ?? Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: hasError ? AppPalette.danger : AppPalette.fieldBorder,
                ),
              ),
              child: content,
            )
          else
            content,
          if (hasError) ...[
            const SizedBox(height: 4),
            Text(
              errorText ?? AppStrings.notFilled,
              style: const TextStyle(
                color: AppPalette.danger,
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Bottom sheet with a single-select list, used for gender, religion, blood
/// type, relationship and bank.
Future<String?> showProfileOptions({
  required BuildContext context,
  required String title,
  required List<String> options,
  required String selected,
}) {
  return showModalBottomSheet<String>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                title,
                style: const TextStyle(
                  color: AppPalette.ink,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.only(bottom: 12),
                children: [
                  for (final option in options)
                    ListTile(
                      title: Text(
                        option,
                        style: const TextStyle(
                          color: AppPalette.ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      trailing: option == selected
                          ? const Icon(
                              Icons.check_rounded,
                              color: AppPalette.accent,
                            )
                          : null,
                      onTap: () => Navigator.of(sheetContext).pop(option),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}
