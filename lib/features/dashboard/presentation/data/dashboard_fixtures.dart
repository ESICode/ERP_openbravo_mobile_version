import 'package:flutter/material.dart';

import '../../../../core/l10n/app_strings.dart';

/// A single headline number on the dashboard.
class DashboardStat {
  const DashboardStat({
    required this.icon,
    required this.label,
    required this.value,
    required this.background,
    required this.accent,
    this.unit,
    this.maskedValue,
    this.valueSize = 22,
    this.action,
  });

  final IconData icon;
  final String label;
  final String value;

  /// Value shown while the card is masked, e.g. `Rp. *******`.
  ///
  /// When set, the card gets the eye toggle and starts masked.
  final String? maskedValue;

  /// Optional small suffix shown after [value], e.g. `hari`.
  final String? unit;

  /// Font size for [value]; the medical balance is shown smaller.
  final double valueSize;

  /// Pastel card fill and matching icon/number colour.
  final Color background;
  final Color accent;

  /// Optional destination when the card is tapped.
  final DashboardAction? action;
}

/// Destinations in the quick-action grid.
enum DashboardAction {
  leaveRequest,
  salarySlip,
  overtime,
  activity,
  manualAttendance,
  announcements,
  more,
  approvals,
}

class DashboardActionItem {
  const DashboardActionItem({
    required this.action,
    required this.icon,
    required this.label,
  });

  final DashboardAction action;
  final IconData icon;
  final String label;
}

/// Static dashboard configuration.
///
/// There is no dashboard API yet, so the summary numbers and announcements are
/// left at a neutral placeholder instead of showing invented values. The quick
/// actions are real navigation, so they stay here until a repository exists.
abstract final class DashboardFixtures {
  static const String unknownValue = '—';

  static const List<DashboardStat> stats = [
    DashboardStat(
      icon: Icons.calendar_today_rounded,
      label: AppStrings.leaveRemaining,
      value: unknownValue,
      background: Color(0xFFEAF7EF),
      accent: Color(0xFF1E9E5A),
    ),
    DashboardStat(
      icon: Icons.work_outline_rounded,
      label: AppStrings.workDays,
      value: unknownValue,
      background: Color(0xFFF4EAFE),
      accent: Color(0xFF8B3FE8),
    ),
    DashboardStat(
      icon: Icons.priority_high_rounded,
      label: AppStrings.pendingApproval,
      value: unknownValue,
      background: Color(0xFFFFF4E4),
      accent: Color(0xFFD98A1F),
      action: DashboardAction.approvals,
    ),
    DashboardStat(
      icon: Icons.favorite_rounded,
      label: AppStrings.medicalRemaining,
      value: unknownValue,
      valueSize: 22,
      background: Color(0xFFEEF1FF),
      accent: Color(0xFF4F5BF7),
    ),
  ];

  static const List<DashboardActionItem> actions = [
    DashboardActionItem(
      action: DashboardAction.leaveRequest,
      icon: Icons.how_to_reg_rounded,
      label: AppStrings.leaveRequest,
    ),
    DashboardActionItem(
      action: DashboardAction.salarySlip,
      icon: Icons.assignment_rounded,
      label: AppStrings.salarySlip,
    ),
    DashboardActionItem(
      action: DashboardAction.overtime,
      icon: Icons.access_time_rounded,
      label: AppStrings.overtime,
    ),
    DashboardActionItem(
      action: DashboardAction.activity,
      icon: Icons.list_alt_rounded,
      label: AppStrings.activity,
    ),
    DashboardActionItem(
      action: DashboardAction.manualAttendance,
      icon: Icons.edit_rounded,
      label: AppStrings.manualAttendance,
    ),
    DashboardActionItem(
      action: DashboardAction.announcements,
      icon: Icons.campaign_rounded,
      label: AppStrings.announcements,
    ),
    DashboardActionItem(
      action: DashboardAction.approvals,
      icon: Icons.fact_check_rounded,
      label: AppStrings.approvalMenu,
    ),
    DashboardActionItem(
      action: DashboardAction.more,
      icon: Icons.grid_view_rounded,
      label: AppStrings.more,
    ),
  ];

  /// The quick actions for every signed-in user.
  ///
  /// Aktivitas and Persetujuan are always available. The approval queues show
  /// whatever the backend returns, so the dashboard no longer hides the menu
  /// for non-approver accounts.
  static List<DashboardActionItem?> actionsFor() => actions;
}
