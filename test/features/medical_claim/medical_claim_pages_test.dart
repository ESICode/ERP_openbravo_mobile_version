import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hr_app/app/providers.dart';
import 'package:hr_app/app/router/routes.dart';
import 'package:hr_app/app/theme/app_theme.dart';
import 'package:hr_app/core/l10n/app_strings.dart';
import 'package:hr_app/core/storage/app_database.dart';
import 'package:hr_app/features/approval/presentation/pages/medical_claim_approval_page.dart';
import 'package:hr_app/features/auth/domain/entities/auth_session.dart';
import 'package:hr_app/features/auth/presentation/state/auth_controller.dart';
import 'package:hr_app/features/medical_claim/domain/entities/medical_claim.dart';
import 'package:hr_app/features/medical_claim/medical_claim_providers.dart';
import 'package:hr_app/features/medical_claim/presentation/pages/medical_claim_create_page.dart';
import 'package:hr_app/features/medical_claim/presentation/pages/medical_claim_detail_page.dart';
import 'package:hr_app/features/medical_claim/presentation/pages/medical_claim_page.dart';

import 'medical_claim_test_database.dart';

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
        path: Routes.medicalClaim,
        builder: (_, _) => const MedicalClaimPage(),
        routes: [
          GoRoute(
            path: Routes.medicalClaimCreateSegment,
            builder: (_, _) => const MedicalClaimCreatePage(),
          ),
          GoRoute(
            path: Routes.medicalClaimDetailSegment,
            builder: (_, state) =>
                MedicalClaimDetailPage(id: state.pathParameters['id'] ?? ''),
          ),
        ],
      ),
      GoRoute(
        path: Routes.approvalMedicalClaim,
        builder: (_, _) => const MedicalClaimApprovalPage(),
        routes: [
          GoRoute(
            path: Routes.approvalMedicalClaimDetailSegment,
            builder: (_, state) => MedicalClaimDetailPage(
              id: state.pathParameters['id'] ?? '',
              approvalMode: true,
            ),
          ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);

  final db = await openMedicalClaimTestDatabase(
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
  testWidgets('employee summary shows the balance and own claim history', (
    tester,
  ) async {
    await _pumpRouter(
      tester,
      session: _employee,
      initialLocation: Routes.medicalClaim,
      includeApproverRows: false,
    );

    expect(find.text(AppStrings.medicalClaimTitle), findsOneWidget);
    expect(find.text(AppStrings.medicalClaimBalanceTitle), findsOneWidget);
    expect(find.text('Rp 6,760,000'), findsOneWidget);
    expect(find.text(AppStrings.medicalClaimHistoryTitle), findsOneWidget);
    expect(find.text('MC-2026-012'), findsOneWidget);
    expect(find.text('Rawat jalan'), findsWidgets);
    expect(find.text('Ditinjau'), findsOneWidget);
    expect(find.text('Disetujui'), findsOneWidget);
    expect(find.text('Ditolak'), findsOneWidget);
    // Approver tabs never appear on the employee page.
    expect(
      find.textContaining(AppStrings.medicalClaimPendingTab),
      findsNothing,
    );
  });

  testWidgets('employee can hide the remaining balance', (tester) async {
    await _pumpRouter(
      tester,
      session: _employee,
      initialLocation: Routes.medicalClaim,
      includeApproverRows: false,
    );

    await tester.tap(find.byIcon(Icons.visibility_outlined));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.medicalClaimBalanceHidden), findsOneWidget);
    expect(find.text('Rp 6,760,000'), findsNothing);

    await tester.tap(find.byIcon(Icons.visibility_off_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Rp 6,760,000'), findsOneWidget);
  });

  testWidgets('employee detail shows the claim and approval timeline', (
    tester,
  ) async {
    await _pumpRouter(
      tester,
      session: _employee,
      initialLocation: Routes.medicalClaim,
      includeApproverRows: false,
    );

    await tester.tap(find.text('MC-2026-012'));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.medicalClaimDetailTitle), findsOneWidget);
    expect(
      find.text(AppStrings.medicalClaimEmployeeDetailTitle),
      findsOneWidget,
    );
    expect(find.text('Rp 450,000'), findsOneWidget);
    expect(find.text(AppStrings.medicalClaimDetailSection), findsOneWidget);
    expect(find.text(AppStrings.medicalClaimStatusSection), findsOneWidget);
    expect(find.text(AppStrings.medicalClaimStepSubmitted), findsOneWidget);
    expect(find.text(AppStrings.medicalClaimStepInReview), findsOneWidget);
    expect(find.text(AppStrings.medicalClaimStepPayment), findsOneWidget);
  });

  testWidgets('HR sees the local claim approval queue without a balance', (
    tester,
  ) async {
    await _pumpRouter(
      tester,
      session: _approver,
      initialLocation: Routes.approvalMedicalClaim,
    );

    expect(find.text('Menunggu (9)'), findsOneWidget);
    expect(find.text(AppStrings.approvalsHistoryTab), findsOneWidget);
    expect(find.text(AppStrings.medicalClaimBalanceTitle), findsNothing);
    expect(find.text('Rp 6,760,000'), findsNothing);
    expect(find.text('Syelly Nawilna'), findsWidgets);
  });

  testWidgets('non-HR accounts see an empty claim approval queue', (
    tester,
  ) async {
    await _pumpRouter(
      tester,
      session: _employee,
      initialLocation: Routes.approvalMedicalClaim,
    );

    expect(find.text('Menunggu (0)'), findsOneWidget);
    expect(find.text(AppStrings.approvalMedicalClaimEmpty), findsOneWidget);
    expect(find.text('Syelly Nawilna'), findsNothing);
  });

  testWidgets('HR approves a claim and the queue shrinks', (tester) async {
    await _pumpRouter(
      tester,
      session: _approver,
      initialLocation: Routes.approvalMedicalClaim,
    );

    await tester.tap(find.text('Syelly Nawilna').first);
    await tester.pumpAndSettle();

    expect(
      find.text(AppStrings.medicalClaimApprovalDetailTitle),
      findsOneWidget,
    );
    expect(find.text('Syelly Nawilna'), findsOneWidget);

    await tester.tap(
      find.widgetWithText(FilledButton, AppStrings.medicalClaimApprove),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.medicalClaimApproveSuccess), findsOneWidget);
    expect(find.text('Menunggu (8)'), findsOneWidget);
    expect(find.text('MC-2026-020'), findsNothing);
  });

  testWidgets('rejecting requires an HR note', (tester) async {
    await _pumpRouter(
      tester,
      session: _approver,
      initialLocation: '${Routes.approvalMedicalClaim}/MC-2026-020',
    );

    await tester.tap(
      find.widgetWithText(FilledButton, AppStrings.medicalClaimReject),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.medicalClaimHrNoteMissing), findsWidgets);
    expect(
      find.text(AppStrings.medicalClaimApprovalDetailTitle),
      findsOneWidget,
    );
  });

  testWidgets('create form validates then adds the claim locally', (
    tester,
  ) async {
    await _pumpRouter(
      tester,
      session: _employee,
      initialLocation: Routes.medicalClaim,
      includeApproverRows: false,
    );

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    await tester.tap(
      find.widgetWithText(FilledButton, AppStrings.medicalClaimSubmit),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.medicalClaimRequiredField), findsOneWidget);

    // Let the validation snackbar clear so it cannot cover the submit bar.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Klinik Uji');
    await tester.enterText(fields.at(1), '450000');
    await tester.enterText(fields.at(2), 'Konsultasi dokter umum.');

    await tester.tap(
      find.widgetWithText(FilledButton, AppStrings.medicalClaimSubmit),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.medicalClaimSubmitSuccess), findsOneWidget);
    expect(find.text('Klinik Uji'), findsOneWidget);
    expect(find.text('Rp 450,000'), findsWidgets);
  });

  testWidgets('create returns the filter to the current month', (tester) async {
    await _pumpRouter(
      tester,
      session: _employee,
      initialLocation: Routes.medicalClaim,
      includeApproverRows: false,
    );

    final container = ProviderScope.containerOf(
      tester.element(find.byType(MedicalClaimPage)),
      listen: false,
    );
    final now = DateTime.now();
    final current = DateTime(now.year, now.month);
    final previous = DateTime(now.year, now.month - 1);

    container.read(medicalClaimFilterProvider.notifier).setMonth(previous);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.formatMonthYearLong(previous)), findsWidgets);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Klinik Bulan Lalu');
    await tester.enterText(fields.at(1), '125000');
    await tester.enterText(fields.at(2), 'Kontrol bulan lalu.');

    await tester.tap(
      find.widgetWithText(FilledButton, AppStrings.medicalClaimSubmit),
    );
    await tester.pumpAndSettle();

    // The new claim is saved for today, so the history must snap back even
    // though the user submitted it from a previous-month view.
    expect(container.read(medicalClaimFilterProvider).month, current);
    expect(find.text('Klinik Bulan Lalu'), findsOneWidget);
    expect(find.text(AppStrings.formatMonthYearLong(current)), findsWidgets);
  });

  test('resetToCurrentMonth clears the month and status filters', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final controller = container.read(medicalClaimFilterProvider.notifier);
    final now = DateTime.now();

    controller.setMonth(DateTime(2020, 1));
    controller.setStatus(MedicalClaimStatus.approved);
    controller.resetToCurrentMonth();

    final filter = container.read(medicalClaimFilterProvider);
    expect(filter.month, DateTime(now.year, now.month));
    expect(filter.status, isNull);
  });
}
