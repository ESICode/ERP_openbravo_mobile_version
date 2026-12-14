import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/app/theme/app_theme.dart';
import 'package:hr_app/core/l10n/app_strings.dart';
import 'package:hr_app/features/auth/domain/entities/auth_session.dart';
import 'package:hr_app/features/auth/presentation/state/auth_controller.dart';
import 'package:hr_app/features/leave/domain/entities/leave_request.dart';
import 'package:hr_app/features/leave/leave_providers.dart';
import 'package:hr_app/features/leave/presentation/pages/leave_detail_page.dart';

import 'fake_leave_repository.dart';

class _SignedInAuth extends AuthController {
  @override
  Future<AuthSession?> build() async => const AuthSession(
    userId: '1',
    username: 'jovi@edifly-si.com',
    displayName: 'Jovi',
  );
}

LeaveRequest _decidedRequest() {
  final submittedAt = DateTime(2026, 10, 24, 8, 40);
  return LeaveRequest(
    id: 'leave-1',
    title: 'Cuti tahunan',
    status: LeaveStatus.approved,
    submittedAt: submittedAt,
    startDate: DateTime(2026, 10, 28),
    endDate: DateTime(2026, 10, 29),
    totalDays: 2,
    reason: 'Keperluan keluarga.',
    attachments: const [
      LeaveAttachment(
        name: 'surat-cuti.pdf',
        mimeType: 'application/pdf',
        sizeBytes: 2048,
        url: 'http://example.test/api/files/surat-cuti.pdf',
      ),
    ],
  );
}

final _decidedApprovals = [
  LeaveApproval(
    approverName: 'Syahono',
    status: LeaveStatus.approved,
    decidedAt: DateTime(2026, 10, 24, 9, 15),
    stepLevel: 1,
  ),
  LeaveApproval(
    approverName: 'Haras',
    status: LeaveStatus.approved,
    decidedAt: DateTime(2026, 10, 24, 10, 5),
    stepLevel: 2,
  ),
];

Widget _app(Widget child, FakeLeaveRepository repository) {
  return ProviderScope(
    overrides: [
      authControllerProvider.overrideWith(_SignedInAuth.new),
      leaveRepositoryProvider.overrideWithValue(repository),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      debugShowCheckedModeBanner: false,
      home: child,
    ),
  );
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

  testWidgets('detail centers the request title under the date', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(414 * 3, 894 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final request = _decidedRequest();
    final repository = FakeLeaveRepository(
      detailValue: request,
      approvals: _decidedApprovals,
    );

    await tester.pumpWidget(_app(LeaveDetailPage(id: request.id), repository));
    await tester.pumpAndSettle();

    // The date sits on its own line at the top-right of the card. It shares
    // its text with the start/end dates, so take the first occurrence.
    final dateFinder = find
        .text(AppStrings.formatDate(request.submittedAt))
        .first;
    expect(dateFinder, findsOneWidget);

    // The title is centered and larger, like the mock. It also appears in the
    // "Jenis cuti" row, so the heading is the first match.
    final titleFinder = find.text(request.title);
    expect(titleFinder, findsNWidgets(2));
    final headingFinder = titleFinder.first;

    final title = tester.widget<Text>(headingFinder);
    expect(title.textAlign, TextAlign.center);
    expect(title.style?.fontSize, 26);
    expect(tester.getCenter(headingFinder).dx, closeTo(207, 1));
    expect(
      tester.getTopLeft(dateFinder).dy,
      lessThan(tester.getTopLeft(headingFinder).dy),
    );

    // The rest of the card is unchanged.
    expect(find.text('Informasi pengajuan'), findsOneWidget);
    expect(find.text('Persetujuan pengajuan'), findsOneWidget);
    // Multiple approvers get the same connecting timeline as overtime.
    expect(
      find.byKey(const Key('leave-approval-timeline-line')),
      findsOneWidget,
    );
    // Both approved steps use the check badge, with the name before the time.
    expect(find.byIcon(Icons.check_rounded), findsNWidgets(2));
    expect(find.text('Download'), findsOneWidget);
    expect(repository.lastDetailId, request.id);
  });

  testWidgets('a pending approval shows the clock and waiting label', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(414 * 3, 894 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final request = LeaveRequest(
      id: 'leave-pending',
      title: 'Cuti tahunan',
      status: LeaveStatus.pending,
      submittedAt: DateTime(2026, 10, 26, 8, 40),
      startDate: DateTime(2026, 10, 28),
      endDate: DateTime(2026, 10, 29),
      totalDays: 2,
      reason: 'Keperluan keluarga',
    );
    final repository = FakeLeaveRepository(
      detailValue: request,
      approvals: const [],
    );

    await tester.pumpWidget(_app(LeaveDetailPage(id: request.id), repository));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.access_time_filled_rounded), findsOneWidget);
    expect(find.text(AppStrings.leaveApprovalPending), findsOneWidget);
    expect(find.text(AppStrings.leaveApproverFallback), findsOneWidget);
    // A single fallback approver has nothing to connect.
    expect(find.byKey(const Key('leave-approval-timeline-line')), findsNothing);
  });

  testWidgets('detail shows the server error and retries', (tester) async {
    final repository = FakeLeaveRepository(
      failure: const FormatException('down'),
    );

    await tester.pumpWidget(
      _app(const LeaveDetailPage(id: 'leave-1'), repository),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.tryAgain), findsOneWidget);
    expect(find.text(AppStrings.leaveNotFound), findsNothing);
  });
}
