import 'package:flutter/material.dart';

import '../../app/theme/app_palette.dart';
import '../l10n/app_strings.dart';

/// Opens a month-and-year picker.
///
/// A Material `showDatePicker` always exposes days, so this dialog shows only
/// the year selector and the twelve Indonesian month names. The result is
/// normalised to the first day of the chosen month; callers only read the
/// month and year.
Future<DateTime?> showMonthYearPicker({
  required BuildContext context,
  required DateTime initial,
  int yearsBefore = 5,
  int yearsAfter = 5,
}) {
  return showDialog<DateTime>(
    context: context,
    builder: (_) => _MonthYearPickerDialog(
      initial: initial,
      yearsBefore: yearsBefore,
      yearsAfter: yearsAfter,
    ),
  );
}

class _MonthYearPickerDialog extends StatefulWidget {
  const _MonthYearPickerDialog({
    required this.initial,
    required this.yearsBefore,
    required this.yearsAfter,
  });

  final DateTime initial;
  final int yearsBefore;
  final int yearsAfter;

  @override
  State<_MonthYearPickerDialog> createState() => _MonthYearPickerDialogState();
}

class _MonthYearPickerDialogState extends State<_MonthYearPickerDialog> {
  late int _year;
  late int _month;

  @override
  void initState() {
    super.initState();
    _year = widget.initial.year;
    _month = widget.initial.month;
  }

  int get _firstYear => DateTime.now().year - widget.yearsBefore;

  int get _lastYear => DateTime.now().year + widget.yearsAfter;

  void _changeYear(int delta) {
    final next = _year + delta;
    if (next < _firstYear || next > _lastYear) return;
    setState(() => _year = next);
  }

  void _pick(int month) {
    setState(() => _month = month);
    Navigator.of(context).pop(DateTime(_year, month));
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                AppStrings.monthPickerTitle,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppPalette.ink,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  IconButton(
                    onPressed: _year > _firstYear
                        ? () => _changeYear(-1)
                        : null,
                    tooltip: AppStrings.previousYear,
                    icon: const Icon(Icons.chevron_left_rounded),
                    color: AppPalette.ink,
                  ),
                  Expanded(
                    child: Text(
                      '$_year',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppPalette.ink,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _year < _lastYear ? () => _changeYear(1) : null,
                    tooltip: AppStrings.nextYear,
                    icon: const Icon(Icons.chevron_right_rounded),
                    color: AppPalette.ink,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 2.5,
                children: [
                  for (var index = 1; index <= 12; index++)
                    _MonthTile(
                      label: AppStrings.monthName(index),
                      selected: index == _month,
                      onTap: () => _pick(index),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text(AppStrings.cancel),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MonthTile extends StatelessWidget {
  const _MonthTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppPalette.accent : AppPalette.field,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? Colors.white : AppPalette.ink,
            ),
          ),
        ),
      ),
    );
  }
}
