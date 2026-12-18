import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hr_app/app/router/routes.dart';
import 'package:hr_app/app/theme/app_theme.dart';
import 'package:hr_app/core/error/failure.dart';
import 'package:hr_app/core/l10n/app_strings.dart';
import 'package:hr_app/core/services/attachment_downloader.dart';
import 'package:hr_app/features/auth/domain/entities/auth_session.dart';
import 'package:hr_app/features/auth/presentation/state/auth_controller.dart';
import 'package:hr_app/features/leave/domain/entities/leave_request.dart';
import 'package:hr_app/features/leave/domain/entities/pending_leave_approval.dart';
import 'package:hr_app/features/leave/leave_providers.dart';
import 'package:hr_app/features/leave/presentation/pages/approval_detail_args.dart';
import 'package:hr_app/features/leave/presentation/pages/leave_approval_detail_page.dart';
import 'package:hr_app/features/leave/presentation/pages/leave_approval_page.dart';
import 'package:hr_app/features/leave/presentation/pages/leave_detail_page.dart';
import 'package:hr_app/features/leave/presentation/pages/leave_request_page.dart';
import 'package:hr_app/features/leave/presentation/widgets/leave_widgets.dart';

import 'fake_leave_repository.dart';

const _me = AuthSession(
  userId: '1',
  username: 'jovi@edifly-si.com',
  displayName: 'Jovi',
);

Widget _app(Widget child, FakeLeaveRepository repository) {
  return ProviderScope(
    overrides: [
      leaveRepositoryProvider.overrideWithValue(repository),
      currentSessionProvider.overrideWithValue(_me),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      debugShowCheckedModeBanner: false,
      home: child,
    ),
  );
}

Widget _routedApp(FakeLeaveRepository repository, {ApproverRole? role}) {
  final router = GoRouter(
    initialLocation: Routes.approvalLeave,
    routes: [
      GoRoute(
        path: Routes.approvalLeave,
        builder: (_, _) => const LeaveApprovalPage(),
        routes: [
          GoRoute(
            path: Routes.approvalLeaveDetailSegment,
            builder: (_, state) {
              final extra = state.extra;
              final args = switch (extra) {
                ApprovalDetailArgs value => value,
                PendingLeaveApproval value => ApprovalDetailArgs(
                  preview: value,
                ),
                _ => const ApprovalDetailArgs(),
              };
              return LeaveApprovalDetailPage(
                documentId: state.pathParameters['id'] ?? '',
                preview: args.preview,
                readOnly: args.readOnly,
              );
            },
          ),
        ],
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      leaveRepositoryProvider.overrideWithValue(repository),
      if (role != null) approverRoleProvider.overrideWithValue(role),
    ],
    child: MaterialApp.router(
      theme: AppTheme.light,
      debugShowCheckedModeBanner: false,
      routerConfig: router,
    ),
  );
}

PendingLeaveApproval _pending() {
  final now = DateTime.now();
  return PendingLeaveApproval(
    historyId: 'h1',
    documentId: 'leave-1',
    requesterName: 'Jovi',
    startDate: DateTime(2026, 10, 28),
    endDate: DateTime(2026, 10, 29),
    totalDays: 2,
    // Submitted this month so the default month filter keeps it visible.
    submittedAt: DateTime(now.year, now.month, 19, 8, 40),
    stepLevel: 1,
    documentNo: 'CUTI-2026-0001',
    title: 'Cuti tahunan',
    reason: 'Keperluan keluarga',
  );
}

LeaveRequest _detail() {
  final now = DateTime.now();
  return LeaveRequest(
    id: 'leave-1',
    title: 'Cuti tahunan',
    status: LeaveStatus.pending,
    submittedAt: DateTime(now.year, now.month, 19, 8, 40),
    startDate: DateTime(2026, 10, 28),
    endDate: DateTime(2026, 10, 29),
    totalDays: 2,
    reason: 'Keperluan keluarga',
  );
}

List<LeaveRequest> _requests() {
  final now = DateTime.now();
  return [
    LeaveRequest(
      id: 'leave-1',
      title: 'Izin Absent',
      status: LeaveStatus.approved,
      submittedAt: DateTime(now.year, now.month, 19, 8, 40),
      startDate: DateTime(now.year, now.month, 20),
      endDate: DateTime(now.year, now.month, 20),
      totalDays: 1,
      reason: 'Keperluan keluarga.',
      ownerId: _me.userId,
    ),
    LeaveRequest(
      id: 'leave-2',
      title: 'Izin sakit',
      status: LeaveStatus.rejected,
      submittedAt: DateTime(now.year, now.month, 18, 9, 15),
      startDate: DateTime(now.year, now.month, 19),
      endDate: DateTime(now.year, now.month, 19),
      totalDays: 1,
      reason: 'Kontrol kesehatan.',
      ownerId: _me.userId,
    ),
  ];
}

/// Detail fixture with one server attachment (name and URL, no bytes).
LeaveRequest _detailWithAttachment() {
  final now = DateTime.now();
  return LeaveRequest(
    id: 'leave-1',
    title: 'Cuti tahunan',
    status: LeaveStatus.pending,
    submittedAt: DateTime(now.year, now.month, 19, 8, 40),
    startDate: DateTime(2026, 10, 28),
    endDate: DateTime(2026, 10, 29),
    totalDays: 2,
    reason: 'Keperluan keluarga',
    attachments: const [
      LeaveAttachment(
        name: 'att_1.pdf',
        mimeType: 'application/pdf',
        sizeBytes: 0,
        url: '/api/files/att_1.pdf',
      ),
    ],
  );
}

class _FakeAttachmentDownloader extends AttachmentDownloader {
  _FakeAttachmentDownloader() : super(dio: Dio());

  int calls = 0;
  String? lastName;

  @override
  Future<bool> download({
    required String name,
    String? url,
    String? path,
    Uint8List? bytes,
  }) async {
    calls++;
    lastName = name;
    return true;
  }
}

void main() {
  group('leave request list', () {
    testWidgets('renders the requests returned by the API', (tester) async {
      final requests = _requests();
      final repository = FakeLeaveRepository(requests: requests);

      await tester.pumpWidget(_app(const LeaveRequestPage(), repository));
      await tester.pumpAndSettle();

      final now = DateTime.now();
      expect(repository.lastMonth, DateTime(now.year, now.month));
      expect(repository.lastStatus, isNull);
      expect(find.byType(LeaveRequestCard), findsNWidgets(requests.length));
      expect(find.text(requests.first.title), findsWidgets);
      expect(find.text(AppStrings.tryAgain), findsNothing);

      final first = requests.first;
      expect(
        find.text(
          '${AppStrings.formatDateRange(first.startDate, first.endDate)}'
          ' • ${AppStrings.leaveDayCount(first.totalDays)}',
        ),
        findsWidgets,
      );
      expect(
        find.text(
          '${AppStrings.leaveSubmittedPrefix}'
          '${AppStrings.formatDate(first.submittedAt)}',
        ),
        findsWidgets,
      );
    });

    testWidgets('sends the selected status filter to the API', (tester) async {
      final repository = FakeLeaveRepository();

      await tester.pumpWidget(_app(const LeaveRequestPage(), repository));
      await tester.pumpAndSettle();

      await tester.tap(find.text(AppStrings.leaveStatusAll));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.leaveStatusApproved).last);
      await tester.pumpAndSettle();

      expect(repository.lastStatus, LeaveStatus.approved);
    });

    testWidgets('shows the error state for a failed load', (tester) async {
      final repository = FakeLeaveRepository(failure: const FormatException());

      await tester.pumpWidget(_app(const LeaveRequestPage(), repository));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.unknown), findsOneWidget);
      expect(find.text(AppStrings.tryAgain), findsOneWidget);
    });

    testWidgets('returns to the current month after a successful create', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800 * 3, 1400 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final rows = _requests();
      final repository = FakeLeaveRepository(requests: rows);
      final now = DateTime.now();
      final current = DateTime(now.year, now.month);
      final previous = DateTime(now.year, now.month - 1);
      final created = LeaveRequest(
        id: 'leave-new',
        title: 'Cuti baru',
        status: LeaveStatus.pending,
        submittedAt: DateTime(now.year, now.month, 20, 8),
        startDate: DateTime(now.year, now.month, 24),
        endDate: DateTime(now.year, now.month, 24),
        totalDays: 1,
        reason: 'Keperluan baru.',
        ownerId: _me.userId,
      );
      final router = GoRouter(
        initialLocation: Routes.leaveRequest,
        routes: [
          GoRoute(
            path: Routes.leaveRequest,
            builder: (_, _) => const LeaveRequestPage(),
            routes: [
              GoRoute(
                path: Routes.leaveCreateSegment,
                builder: (context, _) => Scaffold(
                  body: Center(
                    child: TextButton(
                      onPressed: () => context.pop((
                        request: created,
                        month: DateTime(
                          created.startDate.year,
                          created.startDate.month,
                        ),
                        message: '',
                      )),
                      child: const Text('finish-create'),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            leaveRepositoryProvider.overrideWithValue(repository),
            currentSessionProvider.overrideWithValue(_me),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light,
            debugShowCheckedModeBanner: false,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(repository.myRequestLoads, 1);

      // Stands in for the row the server returns after a successful submit.
      rows.add(created);

      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('finish-create'));
      await tester.pumpAndSettle();

      // The form returned the created request; the list inserts it in memory
      // without refetching and shows the row on the current month.
      expect(repository.myRequestLoads, 1);
      expect(repository.lastMonth, current);
      expect(find.text('Cuti baru'), findsOneWidget);
      expect(find.text(AppStrings.formatMonthYearLong(current)), findsWidgets);
      expect(find.text(AppStrings.formatMonthYearLong(previous)), findsNothing);
    });
  });

  group('attachment download', () {
    testWidgets('tapping the lampiran icon saves a server file', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800 * 3, 1400 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final repository = FakeLeaveRepository(
        detailValue: _detailWithAttachment(),
      );
      final downloader = _FakeAttachmentDownloader();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            leaveRepositoryProvider.overrideWithValue(repository),
            leaveAttachmentDownloaderProvider.overrideWithValue(downloader),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            debugShowCheckedModeBanner: false,
            home: const LeaveDetailPage(id: 'leave-1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final card = find
          .ancestor(of: find.text('att_1.pdf'), matching: find.byType(Row))
          .first;
      final button = find.descendant(
        of: card,
        matching: find.byIcon(Icons.download_rounded),
      );

      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(downloader.calls, 1);
      expect(downloader.lastName, 'att_1.pdf');
      expect(find.text(AppStrings.leaveDownloadSuccess), findsOneWidget);
    });
  });

  group('approval queue', () {
    testWidgets('renders the team card details', (tester) async {
      final repository = FakeLeaveRepository(pending: [_pending()]);

      await tester.pumpWidget(_app(const LeaveApprovalPage(), repository));
      await tester.pumpAndSettle();

      final pending = _pending();
      expect(find.text('Jovi'), findsOneWidget);
      expect(find.text('Cuti tahunan'), findsOneWidget);
      expect(find.text('Menunggu'), findsOneWidget);
      expect(
        find.text('${AppStrings.approvalsPendingTab} (1)'),
        findsOneWidget,
      );
      expect(find.text(AppStrings.approvalsTeamTitle), findsOneWidget);
      expect(
        find.text(
          '${AppStrings.formatDateRange(pending.startDate, pending.endDate)}'
          ' • ${AppStrings.leaveDayCount(pending.totalDays)}',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          '${AppStrings.leaveSubmittedPrefix}'
          '${AppStrings.formatDate(pending.submittedAt)}',
        ),
        findsOneWidget,
      );
      // The mock drops the level pill and the document number.
      expect(find.text('CUTI-2026-0001'), findsNothing);
      expect(find.text('${AppStrings.approvalStepLabel} 1'), findsNothing);
    });

    testWidgets('shows the empty state without pending documents', (
      tester,
    ) async {
      final repository = FakeLeaveRepository();

      await tester.pumpWidget(_app(const LeaveApprovalPage(), repository));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.approvalsEmpty), findsOneWidget);
      expect(
        find.text('${AppStrings.approvalsPendingTab} (0)'),
        findsOneWidget,
      );
    });

    testWidgets('switches to Riwayat and lists processed documents', (
      tester,
    ) async {
      final now = DateTime.now();
      final repository = FakeLeaveRepository(
        pending: [_pending()],
        decided: [
          LeaveApproval(
            approverName: 'Budi Santoso',
            status: LeaveStatus.approved,
            decidedAt: DateTime(now.year, now.month, 20, 10),
            stepLevel: 1,
            documentId: 'leave-1',
          ),
        ],
      );

      await tester.pumpWidget(_app(const LeaveApprovalPage(), repository));
      await tester.pumpAndSettle();

      await tester.tap(find.text(AppStrings.approvalsHistoryTab));
      await tester.pumpAndSettle();

      expect(find.text('Jovi'), findsNothing);
      expect(find.text('Budi Santoso'), findsOneWidget);
      expect(find.text(AppStrings.approvalsHistoryEmpty), findsNothing);
    });
  });

  group('approval decisions', () {
    testWidgets('opens the detail and approves without a note', (tester) async {
      final repository = FakeLeaveRepository(
        pending: [_pending()],
        detailValue: _detail(),
      );

      await tester.pumpWidget(_routedApp(repository));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Jovi'));
      await tester.pumpAndSettle();

      // The title is the card heading and the "Jenis pengajuan" row, matching
      // the Detail pengajuan cuti layout.
      expect(find.text('Cuti tahunan'), findsNWidgets(2));
      expect(find.text('Jovi'), findsOneWidget);
      expect(find.text('Keperluan keluarga'), findsOneWidget);
      expect(find.text(AppStrings.approvalInfoSection), findsOneWidget);

      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.approvalNoteAtasan), findsOneWidget);
      expect(find.text(AppStrings.approvalApprove), findsOneWidget);

      await tester.tap(find.text(AppStrings.approvalApprove));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.approvalApproveConfirmTitle), findsOneWidget);

      await tester.tap(find.text(AppStrings.approvalApproveConfirmAction));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(repository.lastDecision, 'approve');
      expect(repository.lastHistoryId, 'h1');
      expect(repository.lastNote, isNull);
      expect(find.text('Pengajuan disetujui.'), findsOneWidget);

      await tester.pumpAndSettle();
      expect(find.text(AppStrings.approvalsEmpty), findsOneWidget);
    });

    testWidgets('reject requires a note and sends it', (tester) async {
      final repository = FakeLeaveRepository(
        pending: [_pending()],
        detailValue: _detail(),
      );

      await tester.pumpWidget(_routedApp(repository));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Jovi'));
      await tester.pumpAndSettle();

      await tester.tap(find.text(AppStrings.approvalReject));
      await tester.pumpAndSettle();

      expect(repository.lastDecision, isNull);
      expect(find.text(AppStrings.approvalNoteMissing), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Berkas tidak lengkap.');
      await tester.tap(find.text(AppStrings.approvalReject));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.approvalRejectConfirmTitle), findsOneWidget);

      await tester.tap(find.text(AppStrings.approvalRejectConfirmAction));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(repository.lastDecision, 'reject');
      expect(repository.lastNote, 'Berkas tidak lengkap.');
      expect(find.text('Pengajuan ditolak.'), findsOneWidget);
    });

    testWidgets('uses the HR note label on the HR account', (tester) async {
      final repository = FakeLeaveRepository(
        pending: [_pending()],
        detailValue: _detail(),
      );

      await tester.pumpWidget(_routedApp(repository, role: ApproverRole.hr));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Jovi'));
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.approvalNoteHr), findsOneWidget);
      expect(find.text(AppStrings.approvalNoteAtasan), findsNothing);
    });

    testWidgets('opens a Riwayat detail read-only without actions', (
      tester,
    ) async {
      final now = DateTime.now();
      final repository = FakeLeaveRepository(
        detailValue: _detail(),
        approvals: [
          LeaveApproval(
            approverName: 'Budi Santoso',
            status: LeaveStatus.approved,
            decidedAt: DateTime(now.year, now.month, 20, 10),
            stepLevel: 1,
            documentId: 'leave-1',
          ),
        ],
        decided: [
          LeaveApproval(
            approverName: 'Budi Santoso',
            status: LeaveStatus.approved,
            decidedAt: DateTime(now.year, now.month, 20, 10),
            stepLevel: 1,
            documentId: 'leave-1',
          ),
        ],
      );

      await tester.pumpWidget(_routedApp(repository));
      await tester.pumpAndSettle();

      await tester.tap(find.text(AppStrings.approvalsHistoryTab));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Budi Santoso'));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.approvalInfoSection), findsOneWidget);
      expect(find.text(AppStrings.approvalHistorySection), findsOneWidget);
      // The decision is final, so neither the note field nor the actions show.
      expect(find.text(AppStrings.approvalNoteAtasan), findsNothing);
      expect(find.text(AppStrings.approvalNoteHr), findsNothing);
      expect(find.text(AppStrings.approvalNoteRequired), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(find.text(AppStrings.approvalApprove), findsNothing);
      expect(find.text(AppStrings.approvalReject), findsNothing);
    });

    testWidgets('shows the server message when the decision fails', (
      tester,
    ) async {
      final repository = FakeLeaveRepository(
        pending: [_pending()],
        detailValue: _detail(),
        decisionFailure: const ServerFailure('Saldo cuti tidak mencukupi.'),
      );

      await tester.pumpWidget(_routedApp(repository));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Jovi'));
      await tester.pumpAndSettle();

      await tester.tap(find.text(AppStrings.approvalApprove));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.approvalApproveConfirmAction));
      await tester.pumpAndSettle();

      expect(find.text('Saldo cuti tidak mencukupi.'), findsOneWidget);
      expect(repository.lastDecision, 'approve');
    });
  });
}
