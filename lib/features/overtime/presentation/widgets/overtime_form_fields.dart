import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/wheel_time_picker.dart';
import '../../domain/entities/overtime_request.dart';

/// Caption above an overtime form field. Lighter than the app's default
/// caption so the labels and the muted values read like the mock.
const Color _labelColor = Color(0xFF7A879D);

class OvertimeFormLabel extends StatelessWidget {
  const OvertimeFormLabel({required this.label, this.suffix, super.key});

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
            height: 1.25,
            color: _labelColor,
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

/// Full-width date box: a long Indonesian date plus the calendar icon.
class OvertimeDateField extends StatelessWidget {
  const OvertimeDateField({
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OvertimeFormLabel(label: label),
        const SizedBox(height: 10),
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: hasError ? AppPalette.danger : AppPalette.fieldBorder,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      value ?? placeholder,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                        color: AppPalette.muted,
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

/// Bordered single-line input for `Judul lembur`.
class OvertimeTextField extends StatelessWidget {
  const OvertimeTextField({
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
        OvertimeFormLabel(label: label),
        const SizedBox(height: 10),
        Container(
          height: 48,
          // Center the input instead of stretching it: a stretched field keeps
          // its text at the top, while a 22px field centered in the 48px box
          // sits exactly on the box's vertical midpoint.
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: hasError ? AppPalette.danger : AppPalette.fieldBorder,
            ),
          ),
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            textInputAction: TextInputAction.next,
            textAlignVertical: TextAlignVertical.center,
            style: const TextStyle(
              color: AppPalette.ink,
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
            ),
            decoration: InputDecoration(
              isDense: true,
              hintText: hint,
              hintStyle: const TextStyle(
                color: AppPalette.muted,
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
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

/// Scroll-wheel picker for one overtime duration.
///
/// Shows the hour and minute wheels together and returns the chosen
/// [Duration], or `null` when the sheet is dismissed.
Future<Duration?> showOvertimeDurationPicker({
  required BuildContext context,
  required String title,
  required Duration initial,
}) {
  return showWheelDurationPicker(
    context: context,
    title: title,
    initial: initial,
  );
}

/// One `HH:MM Jam` box. The page lays out two of them per row.
class OvertimeDurationBox extends StatelessWidget {
  const OvertimeDurationBox({
    required this.value,
    required this.unit,
    required this.onTap,
    this.hasError = false,
    super.key,
  });

  final String value;
  final String unit;
  final VoidCallback onTap;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: hasError ? AppPalette.danger : AppPalette.fieldBorder,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                  color: AppPalette.muted,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                unit,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: AppPalette.faint,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tall bordered text area for the overtime reason.
class OvertimeReasonField extends StatelessWidget {
  const OvertimeReasonField({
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
        OvertimeFormLabel(label: label),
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
              color: AppPalette.muted,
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

/// The optional attachment block: one selected file row per attachment above a
/// drop zone that stays visible, exactly like the mock.
class OvertimeAttachmentField extends StatelessWidget {
  const OvertimeAttachmentField({
    required this.attachments,
    required this.onPick,
    required this.onRemove,
    this.hasError = false,
    super.key,
  });

  final List<OvertimeAttachment> attachments;
  final VoidCallback onPick;
  final ValueChanged<OvertimeAttachment> onRemove;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final borderColor = hasError ? AppPalette.danger : AppPalette.fieldBorder;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              AppStrings.overtimeAttachmentSection,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppPalette.ink,
              ),
            ),
            SizedBox(width: 6),
            Text(
              AppStrings.leaveOptional,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppPalette.muted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        for (final attachment in attachments) ...[
          _SelectedAttachment(
            attachment: attachment,
            onPick: onPick,
            onRemove: () => onRemove(attachment),
          ),
          const SizedBox(height: 9),
        ],
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: onPick,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              height: 116,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: borderColor),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.cloud_download_rounded,
                    size: 34,
                    color: AppPalette.faint,
                  ),
                  SizedBox(height: 8),
                  Text(
                    AppStrings.leaveAttachmentPick,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppPalette.muted,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    AppStrings.overtimeAttachmentTypes,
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
  const _SelectedAttachment({
    required this.attachment,
    required this.onPick,
    required this.onRemove,
  });

  final OvertimeAttachment attachment;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final isPdf = attachment.isPdf;

    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: isPdf ? AppPalette.dangerSurface : AppPalette.infoSurface,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            isPdf ? Icons.picture_as_pdf_rounded : Icons.image_outlined,
            size: 18,
            color: isPdf ? AppPalette.danger : AppPalette.accent,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 180),
              child: InkWell(
                onTap: onPick,
                borderRadius: BorderRadius.circular(8),
                child: Text(
                  attachment.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    height: 1.35,
                    color: AppPalette.muted,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 26,
          height: 26,
          child: Material(
            color: AppPalette.dangerSurface,
            shape: const CircleBorder(),
            child: InkWell(
              onTap: onRemove,
              customBorder: const CircleBorder(),
              child: const Center(
                child: Icon(
                  Icons.close_rounded,
                  size: 16,
                  color: AppPalette.danger,
                ),
              ),
            ),
          ),
        ),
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
