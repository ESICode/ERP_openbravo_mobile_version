import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_visibility_icon.dart';
import '../../../announcements/domain/entities/announcement.dart';
import '../data/dashboard_fixtures.dart';

/// Blue header with the signed-in identity and the floating quick-action card.
class DashboardHeader extends StatelessWidget {
  const DashboardHeader({
    required this.topInset,
    required this.avatar,
    required this.displayName,
    required this.employeeId,
    required this.actions,
    required this.quickActions,
    required this.onAction,
    super.key,
  });

  /// Status-bar height, so the blue block reaches behind it.
  final double topInset;

  /// Already styled account-menu trigger (the white initials circle).
  final Widget avatar;
  final String displayName;
  final String employeeId;

  /// Already styled header actions (the notification bell).
  final Widget actions;

  final List<DashboardActionItem?> quickActions;
  final ValueChanged<DashboardAction> onAction;

  /// Height of the blue block, status bar excluded.
  static const double _blueHeight = 132;

  /// How far the quick-action card rises into the blue block.
  static const double _overlap = 12;

  @override
  Widget build(BuildContext context) {
    final headerHeight = topInset + _blueHeight;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          height: headerHeight,
          padding: EdgeInsets.fromLTRB(16, topInset + 14, 6, 0),
          decoration: const BoxDecoration(
            gradient: AppPalette.headerGradient,
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              avatar,
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      if (employeeId.trim().isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          employeeId,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: Colors.white.withAlpha(204),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Padding(padding: const EdgeInsets.only(top: 6), child: actions),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.only(
            top: headerHeight - _overlap,
            left: 16,
            right: 16,
          ),
          child: DashboardQuickActionsCard(
            items: quickActions,
            onTap: onAction,
          ),
        ),
      ],
    );
  }
}

/// White card with the 2x4 quick-action grid.
class DashboardQuickActionsCard extends StatelessWidget {
  const DashboardQuickActionsCard({
    required this.items,
    required this.onTap,
    super.key,
  });

  final List<DashboardActionItem?> items;
  final ValueChanged<DashboardAction> onTap;

  @override
  Widget build(BuildContext context) {
    const perRow = 4;
    final rows = <Widget>[];
    for (var start = 0; start < items.length; start += perRow) {
      final end = start + perRow > items.length ? items.length : start + perRow;
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = start; i < end; i++)
              Expanded(
                // A null slot is an intentional blank cell: it keeps the grid
                // at four columns without stretching the remaining tiles.
                child: items[i] == null
                    ? const SizedBox.shrink()
                    : _QuickActionTile(
                        item: items[i]!,
                        onTap: () => onTap(items[i]!.action),
                      ),
              ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppPalette.cardShadow,
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: 14),
            rows[i],
          ],
        ],
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({required this.item, required this.onTap});

  final DashboardActionItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppPalette.tile,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(item.icon, size: 22, color: AppPalette.accent),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 28,
              child: Align(
                alignment: Alignment.topCenter,
                child: Text(
                  item.label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    height: 1.2,
                    fontWeight: FontWeight.w500,
                    color: AppPalette.accent,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Week strip with a selectable day and a detail shortcut.
///
/// Selecting a day only drives the attendance card; "Lihat detail" is a
/// placeholder until the full attendance calendar exists.
class DashboardWeekCalendar extends StatelessWidget {
  const DashboardWeekCalendar({
    required this.selectedDate,
    required this.onSelected,
    required this.onSeeDetail,
    super.key,
  });

  final DateTime selectedDate;
  final ValueChanged<DateTime> onSelected;
  final VoidCallback onSeeDetail;

  @override
  Widget build(BuildContext context) {
    // Dart counts Monday as 1; `weekday % 7` makes Sunday the first column.
    final weekStart = selectedDate.subtract(
      Duration(days: selectedDate.weekday % 7),
    );
    final days = [for (var i = 0; i < 7; i++) weekStart.add(Duration(days: i))];

    return Column(
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                AppStrings.calendar,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppPalette.ink,
                ),
              ),
            ),
            _SeeDetailButton(onTap: onSeeDetail),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (final day in days)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: _DayTile(
                    date: day,
                    selected: DateUtils.isSameDay(day, selectedDate),
                    onTap: () => onSelected(day),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _DayTile extends StatelessWidget {
  const _DayTile({
    required this.date,
    required this.selected,
    required this.onTap,
  });

  final DateTime date;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final weekday = AppStrings.shortWeekdays[date.weekday % 7];

    if (selected) {
      return GestureDetector(
        onTap: onTap,
        child: Container(
          height: 62,
          decoration: BoxDecoration(
            gradient: AppPalette.headerGradient,
            borderRadius: BorderRadius.circular(15),
            boxShadow: const [
              BoxShadow(
                color: Color(0x332F63FF),
                blurRadius: 12,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                weekday,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${date.day}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 62,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppPalette.border),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              weekday,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
                color: AppPalette.faint,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${date.day}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppPalette.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Today's attendance: date, completion pill and the two clock times.
class DashboardAttendanceCard extends StatelessWidget {
  const DashboardAttendanceCard({
    required this.dateLabel,
    required this.clockIn,
    required this.clockOut,
    required this.isComplete,
    this.loading = false,
    this.onClockIn,
    this.onClockOut,
    super.key,
  });

  final String dateLabel;
  final String clockIn;
  final String clockOut;
  final bool isComplete;
  final bool loading;
  final VoidCallback? onClockIn;
  final VoidCallback? onClockOut;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppPalette.border),
        boxShadow: AppPalette.softShadow,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  dateLabel,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF475569),
                  ),
                ),
              ),
              if (isComplete) const _CompletePill(),
            ],
          ),
          const SizedBox(height: 14),
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: _TimeColumn(
                    label: AppStrings.clockInShort,
                    time: clockIn,
                    loading: loading,
                    onTap: onClockIn,
                  ),
                ),
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: Color(0xFFDCE5F3),
                ),
                Expanded(
                  child: _TimeColumn(
                    label: AppStrings.clockOutShort,
                    time: clockOut,
                    loading: loading,
                    onTap: onClockOut,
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

class _CompletePill extends StatelessWidget {
  const _CompletePill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppPalette.completeBackground,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Text(
        AppStrings.attendanceComplete,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppPalette.completeText,
        ),
      ),
    );
  }
}

class _TimeColumn extends StatelessWidget {
  const _TimeColumn({
    required this.label,
    required this.time,
    this.loading = false,
    this.onTap,
  });

  final String label;
  final String time;
  final bool loading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppPalette.muted),
            ),
            if (onTap != null) ...[
              const SizedBox(width: 5),
              const Icon(
                Icons.photo_camera_outlined,
                size: 13,
                color: AppPalette.accent,
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        if (loading)
          const SizedBox(
            height: 28,
            child: Center(
              child: SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppPalette.accent,
                ),
              ),
            ),
          )
        else
          Text(
            time,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppPalette.ink,
            ),
          ),
      ],
    );

    if (onTap == null) return content;
    return Semantics(
      button: true,
      label: '$label, ambil foto presensi',
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: content,
          ),
        ),
      ),
    );
  }
}

/// 2x2 pastel summary cards.
class DashboardSummaryGrid extends StatelessWidget {
  const DashboardSummaryGrid({
    required this.stats,
    required this.revealSensitive,
    required this.onToggleSensitive,
    this.onStatAction,
    super.key,
  });

  final List<DashboardStat> stats;

  /// Whether the masked value of a sensitive card is revealed.
  final bool revealSensitive;

  final VoidCallback onToggleSensitive;

  /// Called when a card marked with an action is tapped.
  final ValueChanged<DashboardAction>? onStatAction;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < stats.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: DashboardSummaryCard(
                    stat: stats[i],
                    revealSensitive: revealSensitive,
                    onToggleSensitive: onToggleSensitive,
                    onTap: _tapFor(stats[i]),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: i + 1 < stats.length
                      ? DashboardSummaryCard(
                          stat: stats[i + 1],
                          revealSensitive: revealSensitive,
                          onToggleSensitive: onToggleSensitive,
                          onTap: _tapFor(stats[i + 1]),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  VoidCallback? _tapFor(DashboardStat stat) {
    final action = stat.action;
    final handler = onStatAction;
    if (action == null || handler == null) return null;
    return () => handler(action);
  }
}

class DashboardSummaryCard extends StatelessWidget {
  const DashboardSummaryCard({
    required this.stat,
    required this.revealSensitive,
    required this.onToggleSensitive,
    this.onTap,
    super.key,
  });

  final DashboardStat stat;
  final bool revealSensitive;
  final VoidCallback onToggleSensitive;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isSensitive = stat.maskedValue != null;
    final value = isSensitive && !revealSensitive
        ? stat.maskedValue!
        : stat.value;

    final card = Container(
      padding: EdgeInsets.fromLTRB(14, 12, isSensitive ? 8 : 12, 14),
      decoration: BoxDecoration(
        color: stat.background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: isSensitive
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(stat.icon, size: 20, color: stat.accent),
                    const Spacer(),
                    _SensitiveVisibilityButton(
                      visible: revealSensitive,
                      onTap: onToggleSensitive,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                _SummaryLabel(stat: stat),
                const SizedBox(height: 14),
                _SummaryValue(stat: stat, value: value),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _SummaryLabel(stat: stat)),
                    const SizedBox(width: 6),
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(150),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(stat.icon, size: 16, color: stat.accent),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _SummaryValue(stat: stat, value: value),
              ],
            ),
    );

    final tap = onTap;
    if (tap == null) return card;
    return GestureDetector(
      onTap: tap,
      behavior: HitTestBehavior.opaque,
      child: card,
    );
  }
}

class _SummaryLabel extends StatelessWidget {
  const _SummaryLabel({required this.stat});

  final DashboardStat stat;

  @override
  Widget build(BuildContext context) {
    return Text(
      stat.label,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 11.5,
        height: 1.25,
        fontWeight: FontWeight.w600,
        color: stat.accent,
      ),
    );
  }
}

class _SummaryValue extends StatelessWidget {
  const _SummaryValue({required this.stat, required this.value});

  final DashboardStat stat;
  final String value;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            value,
            maxLines: 1,
            style: TextStyle(
              fontSize: stat.valueSize,
              fontWeight: FontWeight.w700,
              color: stat.accent,
            ),
          ),
          if (stat.unit != null) ...[
            const SizedBox(width: 3),
            Text(
              stat.unit!,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: stat.accent,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SensitiveVisibilityButton extends StatelessWidget {
  const _SensitiveVisibilityButton({
    required this.visible,
    required this.onTap,
  });

  final bool visible;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 32,
      height: 32,
      child: IconButton(
        onPressed: onTap,
        icon: AppVisibilityIcon(
          obscured: !visible,
          color: AppPalette.faint,
          size: 18,
        ),
        iconSize: 18,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
        highlightColor: Colors.transparent,
        splashColor: Colors.transparent,
        hoverColor: Colors.transparent,
        focusColor: Colors.transparent,
        tooltip: visible
            ? AppStrings.hideMedicalBalance
            : AppStrings.showMedicalBalance,
      ),
    );
  }
}

class DashboardSectionHeader extends StatelessWidget {
  const DashboardSectionHeader({
    required this.title,
    required this.onSeeDetail,
    super.key,
  });

  final String title;
  final VoidCallback onSeeDetail;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppPalette.ink,
            ),
          ),
        ),
        _SeeDetailButton(onTap: onSeeDetail),
      ],
    );
  }
}

class _SeeDetailButton extends StatelessWidget {
  const _SeeDetailButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: AppPalette.accent,
        padding: EdgeInsets.zero,
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      child: const Text(AppStrings.seeDetail),
    );
  }
}

class DashboardAnnouncementCard extends StatelessWidget {
  const DashboardAnnouncementCard({
    required this.announcement,
    required this.onTap,
    super.key,
  });

  final Announcement announcement;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final publisher = announcement.hasOrganization
        ? announcement.displayOrganization
        : announcement.categoryTitle.trim();
    final date = announcement.startDate ?? announcement.createdAt;
    final meta = [
      if (publisher.isNotEmpty) publisher,
      if (date != null) AppStrings.formatDate(date),
    ].join(' · ');

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.border),
        boxShadow: AppPalette.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 4, color: AppPalette.accent),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppPalette.tile,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: const Icon(
                            Icons.campaign_rounded,
                            size: 22,
                            color: AppPalette.accent,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (meta.isNotEmpty) ...[
                                Text(
                                  meta,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                    color: AppPalette.faint,
                                  ),
                                ),
                                const SizedBox(height: 6),
                              ],
                              Text(
                                announcement.title.trim().isEmpty
                                    ? AppStrings.announcementFallbackTitle
                                    : announcement.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppPalette.ink,
                                ),
                              ),
                              if (announcement.description
                                  .trim()
                                  .isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  announcement.description,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    height: 1.45,
                                    color: AppPalette.muted,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 22,
                          color: AppPalette.faint,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
