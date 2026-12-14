import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/month_year_field.dart';
import '../../../../core/widgets/month_year_picker.dart';
import '../../domain/entities/leave_request.dart';

/// Status options in the leave filter.
enum LeaveStatusFilter { all, approved, rejected, pending }

extension LeaveStatusFilterX on LeaveStatusFilter {
  LeaveStatus? get status => switch (this) {
    LeaveStatusFilter.all => null,
    LeaveStatusFilter.approved => LeaveStatus.approved,
    LeaveStatusFilter.rejected => LeaveStatus.rejected,
    LeaveStatusFilter.pending => LeaveStatus.pending,
  };

  String get label => switch (this) {
    LeaveStatusFilter.all => AppStrings.leaveStatusAll,
    LeaveStatusFilter.approved => AppStrings.leaveStatusApproved,
    LeaveStatusFilter.rejected => AppStrings.leaveStatusRejected,
    LeaveStatusFilter.pending => AppStrings.leaveStatusPending,
  };
}

extension LeaveStatusX on LeaveStatus {
  String get label => switch (this) {
    LeaveStatus.approved => AppStrings.leaveStatusApproved,
    LeaveStatus.rejected => AppStrings.leaveStatusRejected,
    LeaveStatus.pending => AppStrings.leaveStatusPending,
    LeaveStatus.cancelled => AppStrings.leaveStatusCancelled,
  };

  Color get background => switch (this) {
    LeaveStatus.approved => AppPalette.successSurface,
    LeaveStatus.rejected => AppPalette.dangerSurface,
    LeaveStatus.pending => const Color(0xFFFFF4E4),
    LeaveStatus.cancelled => const Color(0xFFF1F5F9),
  };

  Color get foreground => switch (this) {
    LeaveStatus.approved => AppPalette.success,
    LeaveStatus.rejected => AppPalette.danger,
    LeaveStatus.pending => const Color(0xFFD98A1F),
    LeaveStatus.cancelled => AppPalette.muted,
  };

  IconData get icon => switch (this) {
    LeaveStatus.approved => Icons.check_rounded,
    LeaveStatus.rejected => Icons.close_rounded,
    LeaveStatus.pending => Icons.access_time_filled_rounded,
    LeaveStatus.cancelled => Icons.close_rounded,
  };

  /// Colour of the circular status badge on an approval row.
  ///
  /// The approved badge is teal, matching the check icon, while the document
  /// pill keeps the green [success] colour.
  Color get approvalColor => switch (this) {
    LeaveStatus.approved => const Color(0xFF1FA79B),
    LeaveStatus.rejected => AppPalette.danger,
    LeaveStatus.pending => const Color(0xFFD98A1F),
    LeaveStatus.cancelled => AppPalette.danger,
  };

  Color get approvalSurface => switch (this) {
    LeaveStatus.approved => const Color(0xFFE3F6F3),
    LeaveStatus.rejected => AppPalette.dangerSurface,
    LeaveStatus.pending => const Color(0xFFFFF4E4),
    LeaveStatus.cancelled => AppPalette.dangerSurface,
  };

  /// Label for an approval step: the queue calls the waiting state by its full
  /// name, while a document badge stays short.
  String get approvalLabel => switch (this) {
    LeaveStatus.approved => AppStrings.leaveStatusApproved,
    LeaveStatus.rejected => AppStrings.leaveStatusRejected,
    LeaveStatus.pending => AppStrings.leaveApprovalPending,
    LeaveStatus.cancelled => AppStrings.leaveStatusCancelled,
  };
}

/// White card with the remaining leave balance.
///
/// [balance] is `null` until a balance endpoint exists; the card then shows a
/// neutral dash instead of a made-up number.
class LeaveBalanceCard extends StatelessWidget {
  const LeaveBalanceCard({required this.balance, super.key});

  final int? balance;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 19, 18, 19),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppPalette.cardBorder),
        boxShadow: AppPalette.softShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: AppPalette.iconTile,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFD8E0FF)),
            ),
            child: const Icon(
              Icons.calendar_today_rounded,
              size: 25,
              color: AppPalette.accent,
            ),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                AppStrings.leaveBalanceTitle,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppPalette.accent,
                ),
              ),
              const SizedBox(height: 5),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    balance == null ? '—' : '$balance',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      height: 1.1,
                      color: AppPalette.accent,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    AppStrings.leaveBalanceUnit,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppPalette.accent,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Status and month dropdowns above the request list.
class LeaveFilterBar extends StatelessWidget {
  const LeaveFilterBar({
    required this.status,
    required this.month,
    required this.onStatusChanged,
    required this.onMonthChanged,
    super.key,
  });

  final LeaveStatusFilter status;
  final DateTime month;
  final ValueChanged<LeaveStatusFilter> onStatusChanged;
  final ValueChanged<DateTime> onMonthChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: _FilterColumn(
            label: AppStrings.leaveStatusFilter,
            child: _FilterMenu<LeaveStatusFilter>(
              value: status,
              display: status.label,
              items: [
                for (final filter in LeaveStatusFilter.values)
                  (filter, filter.label),
              ],
              onSelected: onStatusChanged,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 5,
          child: _FilterColumn(
            label: AppStrings.leaveMonthFilter,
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

class _FilterMenu<T> extends StatelessWidget {
  const _FilterMenu({
    required this.value,
    required this.display,
    required this.items,
    required this.onSelected,
  });

  final T value;
  final String display;
  final List<(T, String)> items;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<T>(
      initialValue: value,
      onSelected: onSelected,
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      itemBuilder: (context) => [
        for (final item in items)
          PopupMenuItem<T>(value: item.$1, child: Text(item.$2)),
      ],
      child: Container(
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
      ),
    );
  }
}

/// One leave request row with a left accent, status pill and date range.
class LeaveRequestCard extends StatelessWidget {
  const LeaveRequestCard({
    required this.request,
    required this.onTap,
    super.key,
  });

  final LeaveRequest request;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = switch (request.status) {
      LeaveStatus.approved => AppPalette.accent,
      LeaveStatus.pending => const Color(0xFFD98A1F),
      LeaveStatus.rejected || LeaveStatus.cancelled => AppPalette.danger,
    };

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppPalette.cardBorder),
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
                Container(
                  width: 3,
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 13, 10, 13),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      request.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppPalette.ink,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  LeaveStatusPill(status: request.status),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${AppStrings.formatDateRange(request.startDate, request.endDate)}'
                                ' • ${AppStrings.leaveDayCount(request.totalDays)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  height: 1.35,
                                  color: AppPalette.muted,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${AppStrings.leaveSubmittedPrefix}'
                                '${AppStrings.formatDate(request.submittedAt)}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: AppPalette.faint,
                                ),
                              ),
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

class LeaveStatusPill extends StatelessWidget {
  const LeaveStatusPill({required this.status, super.key});

  final LeaveStatus status;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: status.background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: status.foreground,
        ),
      ),
    );
  }
}
