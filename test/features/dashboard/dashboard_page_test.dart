import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hr_app/app/router/routes.dart';
import 'package:hr_app/app/theme/app_theme.dart';
import 'package:hr_app/core/l10n/app_strings.dart';
import 'package:hr_app/features/announcements/announcements_providers.dart';
import 'package:hr_app/features/announcements/domain/entities/announcement.dart';
import 'package:hr_app/features/attendance/attendance_providers.dart';
import 'package:hr_app/features/attendance/domain/entities/attendance_today.dart';
import 'package:hr_app/features/auth/domain/entities/auth_session.dart';
import 'package:hr_app/features/auth/presentation/state/auth_controller.dart';
import 'package:hr_app/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:hr_app/features/dashboard/presentation/widgets/dashboard_cards.dart';
import 'package:hr_app/features/leave/leave_providers.dart';
import 'package:hr_app/features/more/presentation/pages/more_page.dart';
import 'package:hr_app/features/profile/presentation/pages/profile_page.dart';
import 'package:hr_app/features/profile/profile_providers.dart';

import '../profile/fake_profile_repository.dart';

class _SignedInAuth extends AuthController {
  _SignedInAuth({this.name = 'Syelly Nawilna'});

  final String name;

  /// The `AD_User_ID` from the login response/JWT.
  static const String userId = '73A6A88BCB934BC18F5C95999D03E9E7';

  @override
  Future<AuthSession?> build() async => _session(name);

  void setDisplayName(String value) => state = AsyncData(_session(value));

  static AuthSession _session(String displayName) => AuthSession(
    userId: userId,
    username: 'jovi@edifly-si.com',
    displayName: displayName,
  );
}

ProviderContainer _container({
  String name = 'Syelly Nawilna',
  bool isApprover = false,
  List<Announcement> announcements = const [],
  AttendanceToday? today,
}) {
  return ProviderContainer.test(
    overrides: [
      authControllerProvider.overrideWith(() => _SignedInAuth(name: name)),
      // Keeps the dashboard tests off the network.
      isApproverProvider.overrideWith((ref) async => isApprover),
      profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
      announcementsProvider.overrideWith((ref) async => announcements),
      attendanceTodayProvider.overrideWith((ref) async => today),
    ],
  );
}

Widget _app(ProviderContainer container, Widget child) {
  return UncontrolledProviderScope(
    container: container,
    child: MaterialApp(
      theme: AppTheme.light,
      debugShowCheckedModeBanner: false,
      home: child,
    ),
  );
}

void _usePhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(414 * 3, 894 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('dashboard name comes from the signed-in account', (
    tester,
  ) async {
    _usePhone(tester);
    final container = _container();

    await tester.pumpWidget(_app(container, const DashboardPage()));
    await tester.pumpAndSettle();

    // `Nama lengkap` is the JWT/session identity.
    expect(find.text('Syelly Nawilna'), findsOneWidget);
    expect(find.text('SN'), findsOneWidget);
    // The header shows the signed-in AD user id under the name; the
    // `ID Karyawan` label belongs to the profile card.
    expect(find.text(_SignedInAuth.userId), findsOneWidget);
    expect(find.textContaining(AppStrings.employeeIdLabel), findsNothing);
    expect(find.text('jovi@edifly-si.com'), findsNothing);

    // A refreshed session (same employee, new name from the JWT) updates the
    // header immediately and all consumers read the same value.
    final auth =
        container.read(authControllerProvider.notifier) as _SignedInAuth;
    auth.setDisplayName('Budi Santoso');
    await tester.pumpAndSettle();

    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('BS'), findsOneWidget);
    expect(find.text('Syelly Nawilna'), findsNothing);
  });

  testWidgets('a blank session name falls back to the username', (
    tester,
  ) async {
    _usePhone(tester);
    final container = _container(name: '');

    await tester.pumpWidget(_app(container, const DashboardPage()));
    await tester.pumpAndSettle();

    // The account's username is the fallback when the JWT has no name.
    expect(find.text('jovi@edifly-si.com'), findsOneWidget);
  });

  testWidgets('profile identity card uses the same name and employee id', (
    tester,
  ) async {
    _usePhone(tester);
    final container = _container();

    await tester.pumpWidget(_app(container, const ProfilePage()));
    await tester.pumpAndSettle();

    expect(find.text('Syelly Nawilna'), findsOneWidget);
    // The session's AD user id is shown until an employee number exists.
    expect(
      find.text('${AppStrings.employeeIdLabel} · ${_SignedInAuth.userId}'),
      findsOneWidget,
    );
    expect(find.text('jovi@edifly-si.com'), findsNothing);
  });

  testWidgets('quick-action icons stay on one line when a label wraps', (
    tester,
  ) async {
    _usePhone(tester);
    final container = _container();

    await tester.pumpWidget(_app(container, const DashboardPage()));
    await tester.pumpAndSettle();

    // "Pengajuan Cuti" wraps to two lines; the icon row must still line up.
    final icons = [
      Icons.how_to_reg_rounded,
      Icons.assignment_rounded,
      Icons.access_time_rounded,
      Icons.list_alt_rounded,
    ];
    final tops = [
      for (final icon in icons) tester.getTopLeft(find.byIcon(icon)).dy,
    ];

    for (final top in tops.skip(1)) {
      expect(top, closeTo(tops.first, 0.5));
    }
  });

  testWidgets('approvers get Persetujuan and Aktivitas, never Kalender', (
    tester,
  ) async {
    _usePhone(tester);
    final container = _container(isApprover: true);

    await tester.pumpWidget(_app(container, const DashboardPage()));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.approvalMenu), findsOneWidget);
    expect(find.byIcon(Icons.fact_check_rounded), findsOneWidget);
    // The Kalender slot becomes Aktivitas for approvers.
    expect(find.byIcon(Icons.list_alt_rounded), findsOneWidget);
    expect(find.byIcon(Icons.calendar_month_rounded), findsNothing);
  });

  testWidgets('regular employees also get Aktivitas and Persetujuan', (
    tester,
  ) async {
    _usePhone(tester);
    final container = _container();

    await tester.pumpWidget(_app(container, const DashboardPage()));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.list_alt_rounded), findsOneWidget);
    expect(find.byIcon(Icons.fact_check_rounded), findsOneWidget);
    expect(find.byIcon(Icons.calendar_month_rounded), findsNothing);
  });

  testWidgets('dashboard shows announcements returned by the API', (
    tester,
  ) async {
    _usePhone(tester);
    final container = _container(
      announcements: [
        Announcement(
          id: 'ann-1',
          title: 'Perubahan jam kerja',
          description: 'Jam kerja berubah mulai 1 Desember.',
          categoryTitle: 'Kebijakan',
          organizationName: 'PT Contoh Sejahtera',
          active: true,
          createdAt: DateTime(2026, 11, 20),
        ),
      ],
    );

    await tester.pumpWidget(_app(container, const DashboardPage()));
    await tester.pumpAndSettle();

    expect(find.text('Perubahan jam kerja'), findsOneWidget);
    expect(find.text('Jam kerja berubah mulai 1 Desember.'), findsOneWidget);
    expect(find.textContaining('PT Contoh Sejahtera'), findsOneWidget);
  });

  testWidgets('attendance card shows today\'s fetched clock times', (
    tester,
  ) async {
    _usePhone(tester);
    final now = DateTime.now();
    final container = _container(
      today: AttendanceToday(
        id: 'att-today',
        jamMasuk: DateTime(now.year, now.month, now.day, 8),
        jamKeluar: DateTime(now.year, now.month, now.day, 17),
      ),
    );

    await tester.pumpWidget(_app(container, const DashboardPage()));
    await tester.pumpAndSettle();

    expect(find.text('08:00'), findsOneWidget);
    expect(find.text('17:00'), findsOneWidget);
    expect(find.text(AppStrings.attendanceComplete), findsOneWidget);
  });

  testWidgets('Lainnya quick action opens the module hub', (tester) async {
    _usePhone(tester);
    final container = _container();
    final router = GoRouter(
      initialLocation: Routes.dashboard,
      routes: [
        GoRoute(
          path: Routes.dashboard,
          builder: (_, _) => const DashboardPage(),
        ),
        GoRoute(path: Routes.more, builder: (_, _) => const MorePage()),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.more));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.morePageTitle), findsOneWidget);
    expect(find.text(AppStrings.moreHumanResources), findsOneWidget);
  });

  testWidgets('attendance card clock columns open their clock action', (
    tester,
  ) async {
    _usePhone(tester);
    var clockInTapped = false;
    var clockOutTapped = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: DashboardAttendanceCard(
            dateLabel: 'Kamis, 3 Desember 2026',
            clockIn: '08:00',
            clockOut: AppStrings.unknownValue,
            isComplete: false,
            onClockIn: () => clockInTapped = true,
            onClockOut: () => clockOutTapped = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.clockInShort));
    expect(clockInTapped, isTrue);
    expect(clockOutTapped, isFalse);

    await tester.tap(find.text(AppStrings.clockOutShort));
    expect(clockOutTapped, isTrue);
  });
}
