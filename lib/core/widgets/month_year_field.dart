import 'package:flutter/material.dart';

import '../../app/theme/app_palette.dart';
import '../l10n/app_strings.dart';

/// Month-year filter field shared by the leave and payslip pages.
///
/// Looks like the status dropdown but opens the month/year dialog instead of a
/// list of months. Pass [label] to render the caption above the box; leave it
/// null when the caller already provides its own column.
class MonthYearField extends StatelessWidget {
  const MonthYearField({
    required this.month,
    required this.onTap,
    this.label,
    super.key,
  });

  final DateTime month;
  final VoidCallback onTap;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final field = Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppPalette.fieldBorder),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  AppStrings.formatMonthYearLong(month),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppPalette.ink,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: AppPalette.muted,
              ),
            ],
          ),
        ),
      ),
    );

    if (label == null) return field;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label!,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: AppPalette.faint,
          ),
        ),
        const SizedBox(height: 7),
        field,
      ],
    );
  }
}
