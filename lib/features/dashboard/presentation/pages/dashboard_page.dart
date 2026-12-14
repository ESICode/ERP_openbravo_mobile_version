import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_bottom_bar.dart';
import '../../../../core/widgets/confirm_exit.dart';
import '../../../announcements/announcements_providers.dart';
import '../../../announcements/domain/entities/announcement.dart';
import '../../../attendance/attendance_providers.dart';
import '../../../attendance/domain/entities/attendance_clock.dart';
import '../../../auth/presentation/state/auth_controller.dart';
import '../../../auth/presentation/widgets/account_menu_button.dart';
import '../../../notifications/presentation/widgets/notification_bell.dart';
import '../../../profile/presentation/state/profile_controller.dart';
import '../../../profile/presentation/utils/name_initials.dart';
import '../data/dashboard_fixtures.dart';
import '../widgets/dashboard_cards.dart';

/// Signed-in landing page.
///
/// There is no attendance or leave-summary endpoint yet. Announcements come
/// from the middleware; the summary values stay at a neutral placeholder
/// instead of invented numbers.
class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  final ScrollController _scroll = ScrollController();
  DateTime _selectedDate = DateUtils.dateOnly(DateTime.now());
  DateTime? _clockIn;
  DateTime? _clockOut;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(currentSessionProvider);

    // The router redirects to login as soon as the session disappears; this is
    // only the one frame in between.
    if (session == null) {
      return const Scaffold(body: SizedBox.expand());
    }

    final topInset = MediaQuery.paddingOf(context).top;
    // The header shows the employee's `Nama lengkap` from Informasi pribadi, so
    // the dashboard matches Data pribadi instead of the sign-in email.
    final displayName = ref.watch(profileFullNameProvider);
    final employeeId = ref.watch(profileEmployeeIdProvider);
    final announcements = ref.watch(announcementsProvider);
    final todayAsync = ref.watch(attendanceTodayProvider);
    final today = todayAsync.value;
    final clockIn = _isToday ? _clockIn ?? today?.jamMasuk : null;
    final clockOut = _isToday ? _clockOut ?? today?.jamKeluar : null;
    final attendanceLoading =
        _isToday &&
        todayAsync.isLoading &&
        _clockIn == null &&
        _clockOut == null;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        unawaited(_handleBack(context));
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
          systemNavigationBarColor: Colors.white,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        child: Scaffold(
          backgroundColor: Colors.white,
          body: Stack(
            children: [
              RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(announcementsProvider);
                  ref.invalidate(attendanceTodayProvider);
                  await ref.read(authControllerProvider.notifier).revalidate();
                },
                color: AppPalette.accent,
                backgroundColor: Colors.white,
                child: ListView(
                  controller: _scroll,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  children: [
                    DashboardHeader(
                      topInset: topInset,
                      avatar: AccountMenuButton(
                        child: CircleAvatar(
                          radius: 26,
                          backgroundColor: Colors.white,
                          child: Text(
                            nameInitials(displayName),
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                              color: AppPalette.accent,
                            ),
                          ),
                        ),
                      ),
                      displayName: displayName,
                      employeeId: employeeId,
                      actions: const NotificationBell(
                        iconColor: Colors.white,
                        fillColor: Color(0x24FFFFFF),
                        iconSize: 22,
                      ),
                      quickActions: DashboardFixtures.actionsFor(),
                      onAction: (action) => _handleAction(context, action),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 22, 16, 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          DashboardWeekCalendar(
                            selectedDate: _selectedDate,
                            onSelected: _selectDate,
                            onSeeDetail: () => _showMessage(
                              context,
                              AppStrings.featureComingSoon,
                            ),
                          ),
                          const SizedBox(height: 18),
                          DashboardAttendanceCard(
                            dateLabel: AppStrings.formatDateWithWeekday(
                              _selectedDate,
                            ),
                            clockIn: clockIn == null
                                ? DashboardFixtures.unknownValue
                                : AppStrings.formatClock(clockIn),
                            clockOut: clockOut == null
                                ? DashboardFixtures.unknownValue
                                : AppStrings.formatClock(clockOut),
                            isComplete: clockIn != null && clockOut != null,
                            loading: attendanceLoading,
                            onClockIn: _isToday
                                ? () => unawaited(
                                    _openClock(AttendanceClockType.clockIn),
                                  )
                                : null,
                            onClockOut: _isToday
                                ? () => unawaited(
                                    _openClock(AttendanceClockType.clockOut),
                                  )
                                : null,
                          ),
                          const SizedBox(height: 24),
                          const Text(
                            AppStrings.monthlySummary,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppPalette.ink,
                            ),
                          ),
                          const SizedBox(height: 12),
                          DashboardSummaryGrid(
                            stats: DashboardFixtures.stats,
                            revealSensitive: false,
                            onToggleSensitive: () {},
                            onStatAction: (action) =>
                                _handleAction(context, action),
                          ),
                          const SizedBox(height: 26),
                          DashboardSectionHeader(
                            title: AppStrings.announcements,
                            onSeeDetail: () =>
                                context.push(Routes.announcements),
                          ),
                          const SizedBox(height: 12),
                          ..._announcementWidgets(context, announcements),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // Keeps the status bar blue while the page scrolls underneath.
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: topInset,
                child: const IgnorePointer(
                  child: ColoredBox(color: AppPalette.headerTop),
                ),
              ),
            ],
          ),
          bottomNavigationBar: AppBottomBar(
            selected: AppTab.home,
            onHome: _scrollToTop,
            onApplications: () =>
                _showMessage(context, AppStrings.featureComingSoon),
            onScan: () => _showMessage(context, AppStrings.featureComingSoon),
            onActivity: () => unawaited(context.push(Routes.activity)),
            onProfile: () => context.push(Routes.profile),
          ),
        ),
      ),
    );
  }

  bool get _isToday => DateUtils.isSameDay(_selectedDate, DateTime.now());

  Future<void> _openClock(AttendanceClockType type) async {
    // Check today's record before opening the camera page so an already
    // completed clock action only shows a snackbar on the dashboard.
    try {
      final today = await ref.read(attendanceRepositoryProvider).today();
      if (!mounted) return;
      final recorded = type == AttendanceClockType.clockIn
          ? today?.hasClockIn ?? false
          : today?.hasClockOut ?? false;
      if (recorded) {
        _showMessage(
          context,
          type == AttendanceClockType.clockIn
              ? AppStrings.clockAlreadyIn
              : AppStrings.clockAlreadyOut,
        );
        return;
      }
    } on Object {
      // A status failure must not block a valid attendance attempt.
    }
    if (!mounted) return;

    final result = await context.push<AttendanceClockResult>(
      Routes.clockPath(type.apiValue),
    );
    if (!mounted || result == null) return;

    final now = DateTime.now();
    setState(() {
      // The selfie page can switch between clock-in and clock-out, so prefer
      // the times echoed by the API and fall back to the submitted type.
      if (result.clockIn != null) _clockIn = result.clockIn;
      if (result.clockOut != null) _clockOut = result.clockOut;
      if (result.clockIn == null && result.clockOut == null) {
        if (result.type == AttendanceClockType.clockIn) {
          _clockIn = now;
        } else {
          _clockOut = now;
        }
      }
    });
    // Pick up the server's authoritative times for the other column too.
    ref.invalidate(attendanceTodayProvider);
    _showMessage(
      context,
      result.message.isEmpty ? AppStrings.clockSuccessFallback : result.message,
    );
  }

  void _selectDate(DateTime date) {
    setState(() => _selectedDate = DateUtils.dateOnly(date));
  }

  void _scrollToTop() {
    if (!_scroll.hasClients) return;
    unawaited(
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  /// This is the app's root page, so back asks before closing.
  static Future<void> _handleBack(BuildContext context) async {
    if (await confirmExit(context)) {
      await SystemNavigator.pop();
    }
  }

  void _handleAction(BuildContext context, DashboardAction action) {
    switch (action) {
      case DashboardAction.leaveRequest:
        unawaited(context.push(Routes.leaveRequest));
      case DashboardAction.salarySlip:
        unawaited(context.push(Routes.payslip));
      case DashboardAction.overtime:
        unawaited(context.push(Routes.overtime));
      case DashboardAction.activity:
        unawaited(context.push(Routes.activity));
      case DashboardAction.approvals:
        unawaited(context.push(Routes.approvals));
      case DashboardAction.more:
        unawaited(context.push(Routes.more));
      case DashboardAction.announcements:
        unawaited(context.push(Routes.announcements));
      case DashboardAction.manualAttendance:
        unawaited(context.push(Routes.attendance));
    }
  }

  /// Latest announcements for the dashboard section, or a compact state.
  List<Widget> _announcementWidgets(
    BuildContext context,
    AsyncValue<List<Announcement>> announcements,
  ) {
    return announcements.when(
      loading: () => const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 22),
          child: Center(
            child: SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ),
      ],
      error: (_, _) => const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 22),
          child: Center(
            child: Text(
              AppStrings.announcementLoadFailed,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppPalette.muted),
            ),
          ),
        ),
      ],
      data: (items) {
        if (items.isEmpty) {
          return const [
            Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  AppStrings.dashboardNoAnnouncements,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppPalette.muted),
                ),
              ),
            ),
          ];
        }

        final latest = items.take(3).toList(growable: false);
        return [
          for (var i = 0; i < latest.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            DashboardAnnouncementCard(
              announcement: latest[i],
              onTap: () => unawaited(
                context.push(Routes.announcementDetailPath(latest[i].id)),
              ),
            ),
          ],
        ];
      },
    );
  }

  static void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
