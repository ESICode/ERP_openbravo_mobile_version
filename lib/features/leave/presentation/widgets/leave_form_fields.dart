import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';

/// Small caption above a form field, with an optional muted suffix such as
/// `(opsional)`.
class LeaveFormLabel extends StatelessWidget {
  const LeaveFormLabel({required this.label, this.suffix, super.key});

  final String label;
  final String? suffix;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppPalette.muted,
          ),
        ),
        if (suffix != null) ...[
          const SizedBox(width: 6),
          Text(
            suffix!,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: AppPalette.faint,
            ),
          ),
        ],
      ],
    );
  }
}

/// Bordered box that opens a picker, used for leave type and delegation.
///
/// The mock draws the same boxed field for every input, so this replaces the
/// borderless profile rows on the create page only.
class LeaveSelectField extends StatelessWidget {
  const LeaveSelectField({
    required this.label,
    required this.placeholder,
    required this.onTap,
    this.value,
    this.leadingIcon,
    this.hasError = false,
    this.height = 50,
    super.key,
  });

  final String label;
  final String placeholder;
  final VoidCallback onTap;
  final String? value;
  final IconData? leadingIcon;
  final bool hasError;
  final double height;

  @override
  Widget build(BuildContext context) {
    final isPlaceholder = value == null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LeaveFormLabel(label: label),
        const SizedBox(height: 10),
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              height: height,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: hasError ? AppPalette.danger : AppPalette.fieldBorder,
                ),
              ),
              child: Row(
                children: [
                  if (leadingIcon != null) ...[
                    Icon(leadingIcon, size: 18, color: AppPalette.muted),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Text(
                      value ?? placeholder,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: isPlaceholder
                            ? FontWeight.w500
                            : FontWeight.w600,
                        color: isPlaceholder
                            ? AppPalette.muted
                            : AppPalette.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: AppPalette.faint,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (hasError) const _FieldError(),
      ],
    );
  }
}

/// Compact date box: `DD/MM/YYYY` plus the calendar icon inside the border.
class LeaveDateField extends StatelessWidget {
  const LeaveDateField({
    required this.label,
    required this.placeholder,
    required this.onTap,
    this.value,
    this.hasError = false,
    super.key,
  });

  final String label;
  final String placeholder;
  final VoidCallback onTap;
  final String? value;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final isPlaceholder = value == null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LeaveFormLabel(label: label),
        const SizedBox(height: 10),
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              height: 42,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: hasError ? AppPalette.danger : AppPalette.border,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      value ?? placeholder,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: isPlaceholder
                            ? FontWeight.w500
                            : FontWeight.w600,
                        color: isPlaceholder
                            ? AppPalette.muted
                            : AppPalette.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 18,
                    color: AppPalette.muted,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (hasError) const _FieldError(),
      ],
    );
  }
}

/// Tall bordered text area for the leave reason.
class LeaveReasonField extends StatelessWidget {
  const LeaveReasonField({
    required this.label,
    required this.controller,
    required this.hint,
    this.hasError = false,
    this.onChanged,
    super.key,
  });

  final String label;
  final TextEditingController controller;
  final String hint;
  final bool hasError;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LeaveFormLabel(label: label),
        const SizedBox(height: 10),
        Container(
          height: 116,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: hasError ? AppPalette.danger : AppPalette.fieldBorder,
            ),
          ),
          child: TextField(
            controller: controller,
            expands: true,
            maxLines: null,
            minLines: null,
            textAlignVertical: TextAlignVertical.top,
            onChanged: onChanged,
            style: const TextStyle(
              color: AppPalette.ink,
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
              height: 1.45,
            ),
            decoration: InputDecoration(
              isDense: true,
              hintText: hint,
              hintStyle: const TextStyle(
                color: AppPalette.muted,
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
                height: 1.45,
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
        ),
        if (hasError) const _FieldError(),
      ],
    );
  }
}

class _FieldError extends StatelessWidget {
  const _FieldError();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: 5),
      child: Text(
        AppStrings.notFilled,
        style: TextStyle(
          color: AppPalette.danger,
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
