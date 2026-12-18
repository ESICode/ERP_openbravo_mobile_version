import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hr_app/app/router/routes.dart';
import 'package:hr_app/app/theme/app_theme.dart';
import 'package:hr_app/core/l10n/app_strings.dart';
import 'package:hr_app/features/attendance/attendance_providers.dart';
import 'package:hr_app/features/attendance/domain/entities/attendance_today.dart';
import 'package:hr_app/features/more/presentation/pages/more_page.dart';

import '../attendance/fake_attendance_repository.dart';

void _usePhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(414 * 3, 894 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Widget _app({FakeAttendanceRepository? repository}) {
  return ProviderScope(
    overrides: [
      attendanceRepositoryProvider.overrideWithValue(
        repository ?? FakeAttendanceRepository(),
      ),
    ],
    child: MaterialApp(theme: AppTheme.light, home: const MorePage()),
  );
}

Widget _routedApp(GoRouter router, {FakeAttendanceRepository? repository}) {
  return ProviderScope(
    overrides: [
      attendanceRepositoryProvider.overrideWithValue(
        repository ?? FakeAttendanceRepository(),
      ),
    ],
    child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
  );
}

void main() {
  testWidgets('shows every module section without an edit button', (
    tester,
  ) async {
    _usePhone(tester);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.morePageTitle), findsOneWidget);
    expect(find.text(AppStrings.moreFavorites), findsOneWidget);
    expect(find.text(AppStrings.moreHumanResources), findsOneWidget);
    expect(find.text(AppStrings.moreSales), findsOneWidget);
    expect(find.text(AppStrings.moreProcurement), findsOneWidget);
    expect(find.text(AppStrings.moreFinance), findsOneWidget);
    expect(find.text(AppStrings.moreInventory), findsOneWidget);

    expect(find.text(AppStrings.morePresensi), findsOneWidget);
    expect(find.text(AppStrings.morePurchaseRequest), findsWidgets);
    expect(find.text(AppStrings.moreStock), findsOneWidget);

    // The reference has an edit affordance in Favoritmu; this build omits it.
    expect(find.text('Ubah'), findsNothing);
    expect(find.text('Atur'), findsNothing);
  });

  testWidgets('unavailable modules show the coming-soon message', (
    tester,
  ) async {
    _usePhone(tester);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    final calendar = find.text(AppStrings.calendar);
    await tester.ensureVisible(calendar);
    await tester.tap(calendar);
    await tester.pump();

    expect(find.text(AppStrings.featureComingSoon), findsOneWidget);
  });

  testWidgets('Presensi opens the clock page', (tester) async {
    _usePhone(tester);
    final router = GoRouter(
      initialLocation: Routes.more,
      routes: [
        GoRoute(path: Routes.more, builder: (_, _) => const MorePage()),
        GoRoute(
          path: Routes.clock,
          builder: (_, _) => const Scaffold(body: Text('clock page')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(_routedApp(router));
    await tester.pumpAndSettle();

    final presensi = find.text(AppStrings.morePresensi);
    await tester.ensureVisible(presensi);
    await tester.tap(presensi);
    await tester.pumpAndSettle();

    expect(find.text('clock page'), findsOneWidget);
  });

  testWidgets('Presensi shows a snackbar when already clocked in', (
    tester,
  ) async {
    _usePhone(tester);
    final router = GoRouter(
      initialLocation: Routes.more,
      routes: [
        GoRoute(path: Routes.more, builder: (_, _) => const MorePage()),
        GoRoute(
          path: Routes.clock,
          builder: (_, _) => const Scaffold(body: Text('clock page')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      _routedApp(
        router,
        repository: FakeAttendanceRepository(
          todayResult: AttendanceToday(jamMasuk: DateTime(2026, 12, 8, 8)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final presensi = find.text(AppStrings.morePresensi);
    await tester.ensureVisible(presensi);
    await tester.tap(presensi);
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.clockAlreadyIn), findsOneWidget);
    expect(find.text('clock page'), findsNothing);
  });

  testWidgets('Medical Claim opens its local page', (tester) async {
    _usePhone(tester);
    final router = GoRouter(
      initialLocation: Routes.more,
      routes: [
        GoRoute(path: Routes.more, builder: (_, _) => const MorePage()),
        GoRoute(
          path: Routes.medicalClaim,
          builder: (_, _) => const Scaffold(body: Text('medical claim page')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(_routedApp(router));
    await tester.pumpAndSettle();

    final medicalClaim = find.text(AppStrings.moreMedicalClaim);
    await tester.ensureVisible(medicalClaim);
    await tester.tap(medicalClaim);
    await tester.pumpAndSettle();

    expect(find.text('medical claim page'), findsOneWidget);
  });

  testWidgets('Reimbursement Claim opens its local page', (tester) async {
    _usePhone(tester);
    final router = GoRouter(
      initialLocation: Routes.more,
      routes: [
        GoRoute(path: Routes.more, builder: (_, _) => const MorePage()),
        GoRoute(
          path: Routes.reimbursement,
          builder: (_, _) => const Scaffold(body: Text('reimbursement page')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(_routedApp(router));
    await tester.pumpAndSettle();

    final reimbursement = find.text(AppStrings.moreReimbursementClaim);
    await tester.ensureVisible(reimbursement);
    await tester.tap(reimbursement);
    await tester.pumpAndSettle();

    expect(find.text('reimbursement page'), findsOneWidget);
  });

  testWidgets('Procurement modules open their local pages', (tester) async {
    _usePhone(tester);
    final router = GoRouter(
      initialLocation: Routes.more,
      routes: [
        GoRoute(path: Routes.more, builder: (_, _) => const MorePage()),
        GoRoute(
          path: Routes.purchaseRequest,
          builder: (_, _) =>
              const Scaffold(body: Text('purchase request page')),
        ),
        GoRoute(
          path: Routes.purchaseOrder,
          builder: (_, _) => const Scaffold(body: Text('purchase order page')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(_routedApp(router));
    await tester.pumpAndSettle();

    final purchaseRequest = find.text(AppStrings.morePurchaseRequest).first;
    await tester.ensureVisible(purchaseRequest);
    await tester.tap(purchaseRequest);
    await tester.pumpAndSettle();
    expect(find.text('purchase request page'), findsOneWidget);

    router.go(Routes.more);
    await tester.pumpAndSettle();

    final purchaseOrder = find.text(AppStrings.morePurchaseOrder);
    await tester.ensureVisible(purchaseOrder);
    await tester.tap(purchaseOrder);
    await tester.pumpAndSettle();
    expect(find.text('purchase order page'), findsOneWidget);
  });
}
