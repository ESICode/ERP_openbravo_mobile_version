import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../app/theme/app_palette.dart';
import '../l10n/app_strings.dart';

/// Scroll-wheel picker for a clock time (hours 00–23, minutes 00–59).
///
/// Shared by the manual-attendance form so both time fields use the same
/// bottom-sheet wheel as the overtime duration fields. Returns `null` when the
/// sheet is dismissed.
Future<TimeOfDay?> showWheelTimePicker({
  required BuildContext context,
  required String title,
  required TimeOfDay initial,
  String indicatorKeyPrefix = 'wheelIndicator',
}) async {
  final selection = await _showWheelSheet(
    context: context,
    title: title,
    initialHours: initial.hour,
    initialMinutes: initial.minute,
    indicatorKeyPrefix: indicatorKeyPrefix,
  );
  if (selection == null) return null;
  return TimeOfDay(hour: selection.hours, minute: selection.minutes);
}

/// Scroll-wheel picker for a duration (hours 00–23, minutes 00–59).
///
/// Returns `null` when the sheet is dismissed.
Future<Duration?> showWheelDurationPicker({
  required BuildContext context,
  required String title,
  required Duration initial,
  String indicatorKeyPrefix = 'overtimeWheelIndicator',
}) async {
  final selection = await _showWheelSheet(
    context: context,
    title: title,
    initialHours: initial.inHours.clamp(0, 23),
    initialMinutes: (initial.inMinutes % 60).clamp(0, 59),
    indicatorKeyPrefix: indicatorKeyPrefix,
  );
  if (selection == null) return null;
  return Duration(hours: selection.hours, minutes: selection.minutes);
}

Future<({int hours, int minutes})?> _showWheelSheet({
  required BuildContext context,
  required String title,
  required int initialHours,
  required int initialMinutes,
  required String indicatorKeyPrefix,
}) {
  return showModalBottomSheet<({int hours, int minutes})>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _WheelSheet(
      title: title,
      initialHours: initialHours,
      initialMinutes: initialMinutes,
      indicatorKeyPrefix: indicatorKeyPrefix,
    ),
  );
}

class _WheelSheet extends StatefulWidget {
  const _WheelSheet({
    required this.title,
    required this.initialHours,
    required this.initialMinutes,
    required this.indicatorKeyPrefix,
  });

  final String title;
  final int initialHours;
  final int initialMinutes;
  final String indicatorKeyPrefix;

  @override
  State<_WheelSheet> createState() => _WheelSheetState();
}

class _WheelSheetState extends State<_WheelSheet> {
  late final FixedExtentScrollController _hoursController;
  late final FixedExtentScrollController _minutesController;
  late int _hours;
  late int _minutes;

  @override
  void initState() {
    super.initState();
    _hours = widget.initialHours.clamp(0, 23);
    _minutes = widget.initialMinutes.clamp(0, 59);
    _hoursController = FixedExtentScrollController(initialItem: _hours);
    _minutesController = FixedExtentScrollController(initialItem: _minutes);
  }

  @override
  void dispose() {
    _hoursController.dispose();
    _minutesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
            child: Text(
              widget.title,
              style: const TextStyle(
                color: AppPalette.ink,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SizedBox(
            height: 200,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _WheelColumn(
                  controller: _hoursController,
                  maxValue: 23,
                  unit: AppStrings.pickerHourUnit,
                  indicatorKey:
                      '${widget.indicatorKeyPrefix}-${AppStrings.pickerHourUnit}',
                  onSelected: (value) => setState(() => _hours = value),
                ),
                const SizedBox(width: 24),
                _WheelColumn(
                  controller: _minutesController,
                  maxValue: 59,
                  unit: AppStrings.pickerMinuteUnit,
                  indicatorKey:
                      '${widget.indicatorKeyPrefix}-${AppStrings.pickerMinuteUnit}',
                  onSelected: (value) => setState(() => _minutes = value),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 46),
                      foregroundColor: AppPalette.muted,
                      side: const BorderSide(color: AppPalette.fieldBorder),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(AppStrings.cancel),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () =>
                        Navigator.of(context)
                            .pop((hours: _hours, minutes: _minutes)),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 46),
                      backgroundColor: AppPalette.accent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(AppStrings.pickerSave),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One scrolling number column with its fixed unit label and blue lines.
class _WheelColumn extends StatelessWidget {
  const _WheelColumn({
    required this.controller,
    required this.maxValue,
    required this.unit,
    required this.indicatorKey,
    required this.onSelected,
  });

  final FixedExtentScrollController controller;
  final int maxValue;
  final String unit;
  final String indicatorKey;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    const numberColumnWidth = 72.0;
    const unitGap = 10.0;
    const itemExtent = 44.0;
    final unitStyle = DefaultTextStyle.of(context).style.merge(
      const TextStyle(
        color: AppPalette.ink,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
    );
    final unitPainter = TextPainter(
      text: TextSpan(text: unit, style: unitStyle),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = numberColumnWidth + unitGap + unitPainter.width;

    return SizedBox(
      width: width,
      height: 200,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Row(
            children: [
              SizedBox(
                width: numberColumnWidth,
                height: 200,
                child: CupertinoPicker(
                  scrollController: controller,
                  itemExtent: itemExtent,
                  diameterRatio: 1.9,
                  squeeze: 1.05,
                  useMagnifier: true,
                  magnification: 1.05,
                  backgroundColor: Colors.transparent,
                  selectionOverlay: null,
                  onSelectedItemChanged: onSelected,
                  children: [
                    for (var value = 0; value <= maxValue; value++)
                      Center(
                        child: Text(
                          value.toString().padLeft(2, '0'),
                          style: const TextStyle(
                            color: AppPalette.ink,
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: unitGap),
              // One fixed unit label for the whole wheel; only the number
              // column scrolls.
              Text(unit, style: unitStyle),
            ],
          ),
          // Blue lines above and below the selected number, running from the
          // number column through the unit label.
          IgnorePointer(
            child: Container(
              key: ValueKey(indicatorKey),
              width: width,
              height: itemExtent,
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: AppPalette.accent, width: 2),
                  bottom: BorderSide(color: AppPalette.accent, width: 2),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
