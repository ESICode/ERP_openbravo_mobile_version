import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../domain/entities/medical_claim.dart';

/// Small caption above a form field, with an optional muted suffix.
class MedicalClaimFormLabel extends StatelessWidget {
  const MedicalClaimFormLabel({required this.label, this.suffix, super.key});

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
          const SizedBox(width: 5),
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

/// Bordered field that opens a picker.
class MedicalClaimSelectField extends StatelessWidget {
  const MedicalClaimSelectField({
    required this.label,
    required this.value,
    required this.onTap,
    this.hasError = false,
    super.key,
  });

  final String label;
  final String value;
  final VoidCallback onTap;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MedicalClaimFormLabel(label: label),
        const SizedBox(height: 9),
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(9),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(9),
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 13),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                  color: hasError ? AppPalette.danger : AppPalette.fieldBorder,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppPalette.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.arrow_drop_down_rounded,
                    size: 21,
                    color: AppPalette.muted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Bordered text field with the label outside the box.
class MedicalClaimTextField extends StatelessWidget {
  const MedicalClaimTextField({
    required this.label,
    required this.controller,
    this.hint,
    this.maxLines = 1,
    this.keyboardType,
    this.inputFormatters,
    this.prefixText,
    this.hasError = false,
    this.onChanged,
    super.key,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final int maxLines;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final String? prefixText;
  final bool hasError;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final multiline = maxLines > 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MedicalClaimFormLabel(label: label),
        const SizedBox(height: 9),
        Container(
          constraints: BoxConstraints(minHeight: multiline ? 108 : 48),
          padding: EdgeInsets.fromLTRB(13, multiline ? 10 : 0, 13, 0),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: hasError ? AppPalette.danger : AppPalette.fieldBorder,
            ),
          ),
          child: Row(
            crossAxisAlignment: multiline
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: [
              if (prefixText != null) ...[
                Padding(
                  padding: EdgeInsets.only(top: multiline ? 2 : 0),
                  child: Text(
                    prefixText!,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppPalette.muted,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: keyboardType,
                  inputFormatters: inputFormatters,
                  maxLines: multiline ? null : 1,
                  minLines: multiline ? 4 : null,
                  onChanged: onChanged,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                    color: AppPalette.ink,
                  ),
                  decoration: InputDecoration(
                    hintText: hint,
                    hintStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: AppPalette.faint,
                    ),
                    isDense: true,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                      vertical: multiline ? 2 : 14,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Formatting helper that writes thousands separators while typing.
class MedicalClaimAmountFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return const TextEditingValue();
    }
    final amount = int.tryParse(digits) ?? 0;
    final formatted = AppStrings.formatAmount(amount);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// Selected attachment row plus the dashed upload drop zone.
class MedicalClaimAttachmentField extends StatelessWidget {
  const MedicalClaimAttachmentField({
    required this.attachment,
    required this.onPick,
    required this.onRemove,
    super.key,
  });

  final MedicalClaimAttachment? attachment;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final current = attachment;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (current != null) ...[
          _SelectedAttachment(attachment: current, onRemove: onRemove),
          const SizedBox(height: 10),
        ],
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(9),
          child: InkWell(
            onTap: onPick,
            borderRadius: BorderRadius.circular(9),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: AppPalette.fieldBorder),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.cloud_download_rounded,
                    size: 38,
                    color: AppPalette.faint,
                  ),
                  SizedBox(height: 8),
                  Text(
                    AppStrings.medicalClaimAttachmentPick,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppPalette.muted,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    AppStrings.medicalClaimAttachmentTypes,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                      color: AppPalette.faint,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SelectedAttachment extends StatelessWidget {
  const _SelectedAttachment({required this.attachment, required this.onRemove});

  final MedicalClaimAttachment attachment;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: AppPalette.fieldBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: attachment.isPdf
                  ? AppPalette.dangerSurface
                  : AppPalette.infoSurface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              attachment.isPdf
                  ? Icons.picture_as_pdf_rounded
                  : Icons.image_outlined,
              size: 21,
              color: attachment.isPdf ? AppPalette.danger : AppPalette.accent,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              attachment.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                height: 1.35,
                color: AppPalette.muted,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 36,
            height: 36,
            child: Material(
              color: AppPalette.dangerSurface,
              shape: const CircleBorder(),
              child: InkWell(
                onTap: onRemove,
                customBorder: const CircleBorder(),
                child: const Center(
                  child: Icon(
                    Icons.close_rounded,
                    size: 19,
                    color: AppPalette.danger,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
