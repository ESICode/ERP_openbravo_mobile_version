import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hr_app/app/providers.dart';
import 'package:hr_app/app/router/routes.dart';
import 'package:hr_app/app/theme/app_theme.dart';
import 'package:hr_app/core/l10n/app_strings.dart';
import 'package:hr_app/core/storage/app_database.dart';
import 'package:hr_app/features/approval/presentation/pages/reimbursement_approval_page.dart';
import 'package:hr_app/features/auth/domain/entities/auth_session.dart';
import 'package:hr_app/features/auth/presentation/state/auth_controller.dart';
import 'package:hr_app/features/reimbursement/presentation/pages/reimbursement_create_page.dart';
import 'package:hr_app/features/reimbursement/presentation/pages/reimbursement_detail_page.dart';
import 'package:hr_app/features/reimbursement/presentation/pages/reimbursement_page.dart';
import 'package:hr_app/features/reimbursement/reimbursement_providers.dart';

import 'reimbursement_test_database.dart';

const _employee = AuthSession(
  userId: '1',
  username: 'syelly',
  displayName: 'Syelly Nawilna',
);

const _approver = AuthSession(
  userId: '2',
  username: 'haras@test.com',
  displayName: 'Haras',
  email: 'haras@test.com',
);

void _usePhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(414 * 3, 894 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Future<void> _pumpRouter(
  WidgetTester tester, {
  required AuthSession session,
  required String initialLocation,
  bool includeApproverRows = true,
}) async {
  _usePhone(tester);
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: Routes.dashboard,
        builder: (_, _) => const Scaffold(body: Text('dashboard')),
      ),
      GoRoute(
        path: Routes.reimbursement,
        builder: (_, _) => const ReimbursementPage(),
        routes: [
          GoRoute(
            path: Routes.reimbursementCreateSegment,
            builder: (_, _) => const ReimbursementCreatePage(),
          ),
          GoRoute(
            path: Routes.reimbursementDetailSegment,
            builder: (_, state) =>
                ReimbursementDetailPage(id: state.pathParameters['id'] ?? ''),
          ),
        ],
      ),
      GoRoute(
        path: Routes.approvalReimbursement,
        builder: (_, _) => const ReimbursementApprovalPage(),
        routes: [
          GoRoute(
            path: Routes.approvalReimbursementDetailSegment,
            builder: (_, state) => ReimbursementDetailPage(
              id: state.pathParameters['id'] ?? '',
              approvalMode: true,
            ),
          ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);

  final db = await openReimbursementTestDatabase(
    includeApproverRows: includeApproverRows,
  );
  addTearDown(db.close);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentSessionProvider.overrideWithValue(session),
        appDatabaseProvider.overrideWithValue(
          AppDatabase(opener: () async => db),
        ),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light,
        debugShowCheckedModeBanner: false,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('employee list shows reimbursement history without a balance', (
    tester,
  ) async {
    await _pumpRouter(
      tester,
      session: _employee,
      initialLocation: Routes.reimbursement,
      includeApproverRows: false,
    );

    expect(find.text(AppStrings.reimbursementTitle), findsOneWidget);
    expect(find.text(AppStrings.reimbursementHistoryTitle), findsOneWidget);
    expect(find.text('RB-2026-012'), findsOneWidget);
    expect(find.text('Ditinjau'), findsOneWidget);
    expect(find.text('Disetujui'), findsOneWidget);
    expect(find.text('Ditolak'), findsOneWidget);
    expect(find.text(AppStrings.medicalClaimBalanceTitle), findsNothing);
  });

  testWidgets('employee detail shows the reimbursement timeline', (
    tester,
  ) async {
    await _pumpRouter(
      tester,
      session: _employee,
      initialLocation: Routes.reimbursement,
      includeApproverRows: false,
    );

    await tester.tap(find.text('RB-2026-012'));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.reimbursementDetailTitle), findsWidgets);
    expect(find.text('Rp 450.000'), findsOneWidget);
    expect(find.text(AppStrings.reimbursementDetailSection), findsOneWidget);
    expect(find.text(AppStrings.reimbursementStatusSection), findsOneWidget);
    expect(find.text(AppStrings.medicalClaimStepSubmitted), findsOneWidget);
    expect(find.text(AppStrings.medicalClaimStepInReview), findsOneWidget);
  });

  testWidgets('HR sees and processes the reimbursement approval queue', (
    tester,
  ) async {
    await _pumpRouter(
      tester,
      session: _approver,
      initialLocation: Routes.approvalReimbursement,
    );

    expect(find.text('Menunggu (5)'), findsOneWidget);
    expect(find.text('Perjalanan dinas 1'), findsOneWidget);

    await tester.tap(find.text('Perjalanan dinas 1'));
    await tester.pumpAndSettle();

    expect(find.text('Rizky Pratama'), findsOneWidget);

    await tester.tap(
      find.widgetWithText(FilledButton, AppStrings.medicalClaimApprove),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.medicalClaimApproveSuccess), findsOneWidget);
    expect(find.text('Menunggu (4)'), findsOneWidget);
    expect(find.text('Perjalanan dinas 1'), findsNothing);
  });

  testWidgets('non-HR accounts see an empty reimbursement queue', (
    tester,
  ) async {
    await _pumpRouter(
      tester,
      session: _employee,
      initialLocation: Routes.approvalReimbursement,
    );

    expect(find.text('Menunggu (0)'), findsOneWidget);
    expect(find.text(AppStrings.approvalReimbursementEmpty), findsOneWidget);
    expect(find.text('Rizky Pratama'), findsNothing);
  });

  testWidgets('create form validates then adds the reimbursement locally', (
    tester,
  ) async {
    await _pumpRouter(
      tester,
      session: _employee,
      initialLocation: Routes.reimbursement,
      includeApproverRows: false,
    );

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    await tester.tap(
      find.widgetWithText(FilledButton, AppStrings.reimbursementSubmit),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.medicalClaimRequiredField), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '450000');
    await tester.enterText(fields.at(1), 'Perjalanan ke bandung');
    await tester.enterText(fields.at(2), 'Pembelian e-Tol dan bensin.');

    await tester.tap(
      find.widgetWithText(FilledButton, AppStrings.reimbursementSubmit),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.reimbursementSubmitSuccess), findsOneWidget);
    expect(find.text('Perjalanan ke bandung'), findsWidgets);
    expect(find.text('Rp 450.000'), findsWidgets);
  });

  testWidgets('create returns the filter to the current month', (tester) async {
    await _pumpRouter(
      tester,
      session: _employee,
      initialLocation: Routes.reimbursement,
      includeApproverRows: false,
    );

    final container = ProviderScope.containerOf(
      tester.element(find.byType(ReimbursementPage)),
      listen: false,
    );
    final now = DateTime.now();
    final current = DateTime(now.year, now.month);
    final previous = DateTime(now.year, now.month - 1);

    container.read(reimbursementFilterProvider.notifier).setMonth(previous);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.formatMonthYearLong(previous)), findsWidgets);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '125000');
    await tester.enterText(fields.at(1), 'Perjalanan bulan lalu');
    await tester.enterText(fields.at(2), 'Pembelian tiket.');

    await tester.tap(
      find.widgetWithText(FilledButton, AppStrings.reimbursementSubmit),
    );
    await tester.pumpAndSettle();

    // The new claim is saved for today, so the history must snap back even
    // though the user submitted it from a previous-month view.
    expect(container.read(reimbursementFilterProvider).month, current);
    expect(find.text('Perjalanan bulan lalu'), findsOneWidget);
    expect(find.text(AppStrings.formatMonthYearLong(current)), findsWidgets);
  });
}
