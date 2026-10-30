import 'package:flutter/material.dart';

import '../../../../core/l10n/app_strings.dart';

/// A single headline number on the dashboard.
class DashboardStat {
  const DashboardStat({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;
}

/// Destinations in the quick-action grid.
enum DashboardAction {
  leaveRequest,
  attendance,
  overtime,
  activity,
  manualAttendance,
  announcements,
  calendar,
  profile,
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

class DashboardAnnouncement {
  const DashboardAnnouncement({required this.title, required this.body});

  final String title;
  final String body;
}

class DashboardActivity {
  const DashboardActivity({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;
}

/// Static demo content for the dashboard.
///
/// There is no dashboard API yet. Keeping the values here means the page is
/// synchronous, and a future repository can replace this object without a UI
/// rewrite.
abstract final class DashboardFixtures {
  static const String clockInTime = '10:25';
  static const String clockOutTime = '-';

  static const List<DashboardStat> stats = [
    DashboardStat(
      icon: Icons.event_available_outlined,
      label: AppStrings.totalWorkDays,
      value: '18',
    ),
    DashboardStat(
      icon: Icons.beach_access_outlined,
      label: AppStrings.leaveBalance,
      value: '0',
    ),
    DashboardStat(
      icon: Icons.pending_actions_outlined,
      label: AppStrings.pendingTasks,
      value: '0',
    ),
    DashboardStat(
      icon: Icons.schedule_outlined,
      label: AppStrings.workHours,
      value: '129j 55m',
    ),
  ];

  static const List<DashboardActionItem> actions = [
    DashboardActionItem(
      action: DashboardAction.leaveRequest,
      icon: Icons.event_note_outlined,
      label: AppStrings.leaveRequest,
    ),
    DashboardActionItem(
      action: DashboardAction.attendance,
      icon: Icons.fingerprint,
      label: AppStrings.attendance,
    ),
    DashboardActionItem(
      action: DashboardAction.overtime,
      icon: Icons.more_time_outlined,
      label: AppStrings.overtime,
    ),
    DashboardActionItem(
      action: DashboardAction.activity,
      icon: Icons.receipt_long_outlined,
      label: AppStrings.activity,
    ),
    DashboardActionItem(
      action: DashboardAction.manualAttendance,
      icon: Icons.edit_calendar_outlined,
      label: AppStrings.manualAttendance,
    ),
    DashboardActionItem(
      action: DashboardAction.announcements,
      icon: Icons.campaign_outlined,
      label: AppStrings.announcements,
    ),
    DashboardActionItem(
      action: DashboardAction.calendar,
      icon: Icons.calendar_month_outlined,
      label: AppStrings.calendar,
    ),
    DashboardActionItem(
      action: DashboardAction.profile,
      icon: Icons.person_outline,
      label: AppStrings.profile,
    ),
  ];

  static const DashboardAnnouncement announcement = DashboardAnnouncement(
    title: 'INI PERCOBAAN TERAKHIR HARUSNYA...',
    body:
        'Halo semua, sehubungan dengan cut-off payroll bulan September 2026, '
        'bersama ini kami mohon...',
  );

  static const DashboardActivity activity = DashboardActivity(
    icon: Icons.task_alt,
    title: 'Tugas Baru Dibuat',
    subtitle: 'Baru saja',
  );
}
