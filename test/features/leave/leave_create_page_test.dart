import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hr_app/app/router/routes.dart';
import 'package:hr_app/app/theme/app_theme.dart';
import 'package:hr_app/core/error/failure.dart';
import 'package:hr_app/core/l10n/app_strings.dart';
import 'package:hr_app/features/leave/data/leave_fixtures.dart';
import 'package:hr_app/features/leave/domain/entities/leave_delegate.dart';
import 'package:hr_app/features/leave/domain/entities/leave_request.dart';
import 'package:hr_app/features/leave/leave_providers.dart';
import 'package:hr_app/features/leave/presentation/pages/leave_create_page.dart';

import 'fake_leave_repository.dart';

typedef _CreateResult = ({
  LeaveRequest request,
  DateTime month,
  String message,
});

Widget _app(
  FakeLeaveRepository repository, {
  ValueChanged<_CreateResult?>? onCreated,
}) {
  final router = GoRouter(
    initialLocation: Routes.leaveRequest,
    routes: [
      GoRoute(
        path: Routes.leaveRequest,
        builder: (_, _) => Scaffold(
          body: Center(
            child: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  final result = await context.push<_CreateResult>(
                    Routes.leaveCreate,
                  );
                  onCreated?.call(result);
                },
                child: const Text('open-create'),
              ),
            ),
          ),
        ),
        routes: [
          GoRoute(
            path: Routes.leaveCreateSegment,
            builder: (_, _) => const LeaveCreatePage(),
          ),
        ],
      ),
    ],
  );

  return ProviderScope(
    overrides: [leaveRepositoryProvider.overrideWithValue(repository)],
    child: MaterialApp.router(
      theme: AppTheme.light,
      debugShowCheckedModeBanner: false,
      routerConfig: router,
    ),
  );
}

Future<void> _openForm(
  WidgetTester tester,
  FakeLeaveRepository repository, {
  ValueChanged<_CreateResult?>? onCreated,
}) async {
  tester.view.physicalSize = const Size(414 * 3, 1400 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(_app(repository, onCreated: onCreated));
  await tester.pumpAndSettle();
  await tester.tap(find.text('open-create'));
  await tester.pumpAndSettle();
}

Future<void> _pickDate(WidgetTester tester, String day) async {
  await tester.tap(find.text(AppStrings.leaveDatePlaceholder).first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(day));
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

Future<void> _fillForm(WidgetTester tester) async {
  await tester.tap(find.text(AppStrings.leaveTypeLabel));
  await tester.pumpAndSettle();
  await tester.tap(find.text(LeaveFixtures.leaveTypes.first));
  await tester.pumpAndSettle();

  await _pickDate(tester, '20');
  await _pickDate(tester, '21');

  await tester.tap(find.text(AppStrings.leaveDelegationHint));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Budi Santoso'));
  await tester.pumpAndSettle();

  await tester.enterText(find.byType(TextField), 'Keperluan keluarga');
}

Future<void> _submit(WidgetTester tester) async {
  await tester.ensureVisible(find.text(AppStrings.leaveSubmit));
  await tester.pumpAndSettle();
  await tester.tap(find.text(AppStrings.leaveSubmit));
  await tester.pump();
  await tester.pump();
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    for (final path in [
      'assets/fonts/Inter-Regular.ttf',
      'assets/fonts/Inter-Medium.ttf',
      'assets/fonts/Inter-Bold.ttf',
    ]) {
      final loader = FontLoader('Inter')..addFont(rootBundle.load(path));
      await loader.load();
    }
  });

  testWidgets('submits the form and returns to the list', (tester) async {
    final repository = FakeLeaveRepository(
      delegatesValue: const [LeaveDelegate(id: 'D1', name: 'Budi Santoso')],
    );

    await _openForm(tester, repository);
    await _fillForm(tester);
    await _submit(tester);

    final now = DateTime.now();
    expect(repository.createCalls, 1);
    expect(repository.lastCreateStart, DateTime(now.year, now.month, 20));
    expect(repository.lastCreateEnd, DateTime(now.year, now.month, 21));
    expect(repository.lastCreateTitle, LeaveFixtures.leaveTypes.first);
    expect(repository.lastCreateReason, 'Keperluan keluarga');
    expect(repository.lastCreateDelegateId, 'D1');
    expect(repository.lastCreateAttachments, isEmpty);
    expect(repository.uploadCalls, 0);
    expect(find.text('open-create'), findsOneWidget);
  });

  testWidgets('hands the new request month back to the list', (tester) async {
    final repository = FakeLeaveRepository(
      delegatesValue: const [LeaveDelegate(id: 'D1', name: 'Budi Santoso')],
    );
    _CreateResult? returned;

    await _openForm(
      tester,
      repository,
      onCreated: (result) => returned = result,
    );
    await _fillForm(tester);
    await _submit(tester);

    // The list inserts the returned request in memory and switches to its
    // month, so the row the user just created is visible immediately.
    final now = DateTime.now();
    expect(returned?.month, DateTime(now.year, now.month));
    expect(returned?.request.id, 'leave-new');
    expect(returned?.request.startDate, DateTime(now.year, now.month, 20));
  });

  testWidgets('hands the backend message back to the list', (tester) async {
    final repository = FakeLeaveRepository(
      delegatesValue: const [LeaveDelegate(id: 'D1', name: 'Budi Santoso')],
      createMessage: 'Pengajuan cuti berhasil dikirim.',
    );
    _CreateResult? returned;

    await _openForm(
      tester,
      repository,
      onCreated: (result) => returned = result,
    );
    await _fillForm(tester);
    await _submit(tester);

    expect(returned?.message, 'Pengajuan cuti berhasil dikirim.');
  });

  testWidgets('requires the mandatory fields before submitting', (
    tester,
  ) async {
    final repository = FakeLeaveRepository();

    await _openForm(tester, repository);
    await _submit(tester);

    expect(repository.createCalls, 0);
    expect(find.text(AppStrings.leaveRequiredField), findsOneWidget);
  });

  testWidgets('shows the server message when submit fails', (tester) async {
    final repository = FakeLeaveRepository(
      delegatesValue: const [LeaveDelegate(id: 'D1', name: 'Budi Santoso')],
      createFailure: const ServerFailure('Saldo cuti tidak mencukupi.'),
    );

    await _openForm(tester, repository);
    await _fillForm(tester);
    await _submit(tester);

    expect(repository.createCalls, 1);
    expect(find.text('Saldo cuti tidak mencukupi.'), findsOneWidget);
    expect(find.text(AppStrings.leaveSubmit), findsOneWidget);
  });
}
