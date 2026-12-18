import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../widgets/procurement_widgets.dart';

/// Calendar page matching the "Pilih Tanggal" mock.
class PurchaseDatePickerPage extends StatefulWidget {
  const PurchaseDatePickerPage({this.initialDate, super.key});

  final DateTime? initialDate;

  @override
  State<PurchaseDatePickerPage> createState() => _PurchaseDatePickerPageState();
}

class _PurchaseDatePickerPageState extends State<PurchaseDatePickerPage> {
  static const List<String> _weekdays = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  late DateTime _selected;
  late DateTime _visibleMonth;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialDate ?? DateTime.now();
    _selected = DateTime(initial.year, initial.month, initial.day);
    _visibleMonth = DateTime(_selected.year, _selected.month);
  }

  void _changeMonth(int delta) {
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
    });
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final daysInMonth = DateTime(
      _visibleMonth.year,
      _visibleMonth.month + 1,
      0,
    ).day;
    final leading =
        DateTime(_visibleMonth.year, _visibleMonth.month, 1).weekday - 1;
    final today = DateUtils.dateOnly(DateTime.now());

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
              title: AppStrings.purchaseDatePickerTitle,
              subtitle: AppStrings.purchaseDatePickerSubtitle,
              topInset: topInset,
              subtitleIndent: false,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: SafeArea(
                top: false,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                  children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppPalette.cardBorder),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              _MonthArrowButton(
                                icon: Icons.chevron_left_rounded,
                                tooltip: AppStrings.purchasePreviousMonth,
                                onTap: () => _changeMonth(-1),
                              ),
                              Expanded(
                                child: Text(
                                  AppStrings.formatMonthYearLong(_visibleMonth),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppPalette.ink,
                                  ),
                                ),
                              ),
                              _MonthArrowButton(
                                icon: Icons.chevron_right_rounded,
                                tooltip: AppStrings.purchaseNextMonth,
                                onTap: () => _changeMonth(1),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              for (final day in _weekdays)
                                Expanded(
                                  child: Text(
                                    day,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w500,
                                      color: AppPalette.muted,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            padding: EdgeInsets.zero,
                            itemCount: leading + daysInMonth,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 7,
                                  mainAxisExtent: 42,
                                ),
                            itemBuilder: (context, index) {
                              if (index < leading) {
                                return const SizedBox.shrink();
                              }
                              final day = index - leading + 1;
                              final date = DateTime(
                                _visibleMonth.year,
                                _visibleMonth.month,
                                day,
                              );
                              final isSelected =
                                  date.year == _selected.year &&
                                  date.month == _selected.month &&
                                  date.day == _selected.day;
                              final isToday =
                                  date.year == today.year &&
                                  date.month == today.month &&
                                  date.day == today.day;
                              return Center(
                                child: InkWell(
                                  onTap: () => setState(() => _selected = date),
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    width: 34,
                                    height: 34,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? AppPalette.accent
                                          : Colors.white,
                                      borderRadius: BorderRadius.circular(8),
                                      border: isSelected
                                          ? null
                                          : isToday
                                          ? Border.all(
                                              color: AppPalette.fieldBorder,
                                            )
                                          : null,
                                    ),
                                    child: Text(
                                      '$day',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: isSelected || isToday
                                            ? FontWeight.w700
                                            : FontWeight.w400,
                                        color: isSelected
                                            ? Colors.white
                                            : isToday
                                            ? AppPalette.accent
                                            : AppPalette.ink,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppPalette.cardBorder),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: AppPalette.infoSurface,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: const Icon(
                              Icons.calendar_today_rounded,
                              size: 16,
                              color: AppPalette.accent,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  AppStrings.purchaseNeededDateLabel,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: AppPalette.muted,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  AppStrings.formatDateWithWeekday(_selected),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppPalette.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: PurchaseActionBar(
          cancelLabel: AppStrings.cancel,
          confirmLabel: AppStrings.purchaseDatePickerSelect,
          onCancel: () => Navigator.of(context).maybePop(),
          onConfirm: () => context.pop(_selected),
        ),
      ),
    );
  }
}

class _MonthArrowButton extends StatelessWidget {
  const _MonthArrowButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: SizedBox.square(
        dimension: 36,
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(9),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(9),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: AppPalette.cardBorder),
              ),
              child: Icon(icon, size: 20, color: AppPalette.muted),
            ),
          ),
        ),
      ),
    );
  }
}
