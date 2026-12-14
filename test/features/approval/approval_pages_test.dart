import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hr_app/app/theme/app_theme.dart';
import 'package:hr_app/core/l10n/app_strings.dart';
import 'package:hr_app/features/approval/approval_providers.dart';
import 'package:hr_app/features/approval/domain/entities/approval_history_entry.dart';
import 'package:hr_app/features/approval/domain/entities/pending_attendance_approval.dart';
import 'package:hr_app/features/approval/domain/entities/pending_overtime_approval.dart';
import 'package:hr_app/features/approval/presentation/pages/approval_hub_page.dart';
import 'package:hr_app/features/approval/presentation/pages/attendance_approval_detail_page.dart';
import 'package:hr_app/features/approval/presentation/pages/attendance_approval_page.dart';
import 'package:hr_app/features/approval/presentation/pages/overtime_approval_detail_page.dart';
import 'package:hr_app/features/approval/presentation/pages/overtime_approval_page.dart';
import 'package:hr_app/features/auth/domain/entities/auth_session.dart';
import 'package:hr_app/features/auth/presentation/state/auth_controller.dart';
import 'package:hr_app/features/leave/domain/entities/leave_request.dart';
import 'package:hr_app/features/overtime/overtime_providers.dart';

import 'fake_approval_repository.dart';

const _me = AuthSession(
  userId: '1',
  username: 'jovi@edifly-si.com',
  displayName: 'Jovi',
);

Widget _app(Widget child, FakeApprovalRepository repository) {
  return ProviderScope(
    overrides: [
      approvalRepositoryProvider.overrideWithValue(repository),
      currentSessionProvider.overrideWithValue(_me),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      debugShowCheckedModeBanner: false,
      home: child,
    ),
  );
}

Widget _routedApp({
  required Widget detail,
  required FakeApprovalRepository repository,
  List<Override> overrides = const [],
}) {
  final router = GoRouter(
    initialLocation: '/detail',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('home')),
      ),
      GoRoute(path: '/detail', builder: (_, _) => detail),
    ],
  );

  return ProviderScope(
    overrides: [
      approvalRepositoryProvider.overrideWithValue(repository),
      currentSessionProvider.overrideWithValue(_me),
      ...overrides,
    ],
    child: MaterialApp.router(
      theme: AppTheme.light,
      debugShowCheckedModeBanner: false,
      routerConfig: router,
    ),
  );
}

PendingOvertimeApproval _pendingOvertime() {
  final now = DateTime.now();
  return PendingOvertimeApproval(
    historyId: 'h-ot',
    documentId: 'ot-1',
    requesterName: 'Budi Santoso',
    overtimeDate: DateTime(now.year, now.month, 26),
    submittedAt: DateTime(now.year, now.month, 26, 9, 30),
    title: 'Lembur Closing Laporan Bulanan',
    reason: 'Pekerjaan mendesak',
    duration: const Duration(hours: 2),
    breakDuration: const Duration(minutes: 30),
    afterWorkDuration: const Duration(hours: 1, minutes: 30),
    afterBreakDuration: const Duration(minutes: 15),
    beforeWorkDuration: const Duration(minutes: 30),
    beforeBreakDuration: const Duration(minutes: 15),
    stepLevel: 1,
  );
}

PendingAttendanceApproval _pendingAttendance() {
  final now = DateTime.now();
  return PendingAttendanceApproval(
    historyId: 'h-at',
    documentId: 'at-1',
    requesterName: 'Sari Wulandari',
    submittedAt: DateTime(now.year, now.month, 26, 8, 5),
    reason: 'Lupa absen masuk',
    jamMasuk: DateTime(now.year, now.month, 26, 8, 0),
    jamKeluar: DateTime(now.year, now.month, 26, 17, 0),
    lokasiMasuk: 'Kantor Pusat',
    lokasiKeluar: 'Kantor Pusat',
    catatanMasuk: 'Lupa tap',
    catatanKeluar: '',
    stepLevel: 1,
  );
}

void main() {
  group('approval hub', () {
    testWidgets('lists the five approval queues', (tester) async {
      await tester.pumpWidget(
        _app(const ApprovalHubPage(), FakeApprovalRepository()),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.approvalHubTitle), findsOneWidget);
      expect(find.text(AppStrings.approvalLeaveMenu), findsOneWidget);
      expect(find.text(AppStrings.approvalOvertimeMenu), findsOneWidget);
      expect(find.text(AppStrings.approvalAttendanceMenu), findsOneWidget);
      expect(find.text(AppStrings.approvalMedicalClaimMenu), findsOneWidget);
      expect(find.text(AppStrings.approvalReimbursementMenu), findsOneWidget);
    });
  });

  group('overtime queue', () {
    testWidgets('renders the pending card details', (tester) async {
      final repository = FakeApprovalRepository(overtime: [_pendingOvertime()]);

      await tester.pumpWidget(_app(const OvertimeApprovalPage(), repository));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.approvalOvertimeTitle), findsOneWidget);
      expect(find.text('Budi Santoso'), findsOneWidget);
      // The card shows the overtime title (judul lembur), not the reason.
      expect(find.text('Lembur Closing Laporan Bulanan'), findsOneWidget);
      expect(find.text('Pekerjaan mendesak'), findsNothing);
      expect(find.textContaining('02 Jam 00 Menit'), findsOneWidget);
      expect(find.text(AppStrings.approvalOvertimeEmpty), findsNothing);
    });

    testWidgets('shows the empty history state', (tester) async {
      final repository = FakeApprovalRepository(overtime: [_pendingOvertime()]);

      await tester.pumpWidget(_app(const OvertimeApprovalPage(), repository));
      await tester.pumpAndSettle();

      await tester.tap(find.text(AppStrings.approvalsHistoryTab));
      await tester.pumpAndSettle();

      expect(
        find.text(AppStrings.approvalOvertimeHistoryEmpty),
        findsOneWidget,
      );
    });

    testWidgets('shows only overtime rows in history', (tester) async {
      final now = DateTime.now();
      final repository = FakeApprovalRepository(
        historyValue: [
          ApprovalHistoryEntry(
            historyId: 'h1',
            documentId: 'ot-1',
            documentType: ApprovalDocumentType.overtime,
            approverName: 'Budi Santoso',
            status: LeaveStatus.approved,
            stepLevel: 1,
            decidedAt: DateTime(now.year, now.month, 26, 10),
          ),
          ApprovalHistoryEntry(
            historyId: 'h2',
            documentId: 'leave-1',
            documentType: ApprovalDocumentType.leave,
            approverName: 'Sari Wulandari',
            status: LeaveStatus.approved,
            stepLevel: 1,
            decidedAt: DateTime(now.year, now.month, 26, 11),
          ),
        ],
      );

      await tester.pumpWidget(_app(const OvertimeApprovalPage(), repository));
      await tester.pumpAndSettle();

      await tester.tap(find.text(AppStrings.approvalsHistoryTab));
      await tester.pumpAndSettle();

      expect(find.text('Budi Santoso'), findsOneWidget);
      expect(find.text('Sari Wulandari'), findsNothing);
    });
  });

  group('attendance queue', () {
    testWidgets('renders the pending card details', (tester) async {
      final repository = FakeApprovalRepository(
        attendance: [_pendingAttendance()],
      );

      await tester.pumpWidget(_app(const AttendanceApprovalPage(), repository));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.approvalAttendanceTitle), findsOneWidget);
      expect(find.text('Sari Wulandari'), findsOneWidget);
      expect(find.text('Lupa absen masuk'), findsNothing);
      expect(find.text(AppStrings.attendanceClockInLabel), findsOneWidget);
      expect(find.text(AppStrings.attendanceClockOutLabel), findsOneWidget);
      expect(find.textContaining('08:00'), findsOneWidget);
      expect(find.text(AppStrings.approvalAttendanceEmpty), findsNothing);
    });

    testWidgets('hides the missing clock-out line', (tester) async {
      final preview = _pendingAttendance();
      final repository = FakeApprovalRepository(
        attendance: [
          PendingAttendanceApproval(
            historyId: preview.historyId,
            documentId: preview.documentId,
            requesterName: preview.requesterName,
            submittedAt: preview.submittedAt,
            reason: preview.reason,
            jamMasuk: preview.jamMasuk,
            catatanMasuk: preview.catatanMasuk,
            stepLevel: preview.stepLevel,
          ),
        ],
      );

      await tester.pumpWidget(_app(const AttendanceApprovalPage(), repository));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.attendanceClockInLabel), findsOneWidget);
      expect(find.text(AppStrings.attendanceClockOutLabel), findsNothing);
    });
  });

  group('overtime detail', () {
    testWidgets('shows the preview and approves', (tester) async {
      final preview = _pendingOvertime();
      final repository = FakeApprovalRepository(overtime: [preview]);

      await tester.pumpWidget(
        _routedApp(
          repository: repository,
          detail: OvertimeApprovalDetailPage(
            documentId: preview.documentId,
            preview: preview,
          ),
          overrides: [
            overtimeDetailProvider.overrideWith(
              (ref, id) async => throw StateError('offline'),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Lembur Closing Laporan Bulanan'), findsNWidgets(2));
      expect(find.text('Budi Santoso'), findsOneWidget);
      expect(find.text('Pekerjaan mendesak'), findsOneWidget);
      expect(find.text(AppStrings.approvalInfoSection), findsOneWidget);

      await tester.tap(find.text(AppStrings.approvalApprove));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.approvalApproveConfirmTitle), findsOneWidget);

      await tester.tap(find.text(AppStrings.approvalApproveConfirmAction));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(repository.lastDecision, 'approve');
      expect(repository.lastHistoryId, 'h-ot');
      expect(repository.lastNote, isNull);
    });

    testWidgets('cancelling the approve confirmation sends nothing', (
      tester,
    ) async {
      final preview = _pendingOvertime();
      final repository = FakeApprovalRepository(overtime: [preview]);

      await tester.pumpWidget(
        _routedApp(
          repository: repository,
          detail: OvertimeApprovalDetailPage(
            documentId: preview.documentId,
            preview: preview,
          ),
          overrides: [
            overtimeDetailProvider.overrideWith(
              (ref, id) async => throw StateError('offline'),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text(AppStrings.approvalApprove));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.approvalApproveConfirmTitle), findsOneWidget);

      await tester.tap(find.text(AppStrings.approvalCancel));
      await tester.pumpAndSettle();

      expect(repository.lastDecision, isNull);
      expect(find.text(AppStrings.approvalApproveConfirmTitle), findsNothing);
    });

    testWidgets('reject requires a note', (tester) async {
      final preview = _pendingOvertime();
      final repository = FakeApprovalRepository(overtime: [preview]);

      await tester.pumpWidget(
        _routedApp(
          repository: repository,
          detail: OvertimeApprovalDetailPage(
            documentId: preview.documentId,
            preview: preview,
          ),
          overrides: [
            overtimeDetailProvider.overrideWith(
              (ref, id) async => throw StateError('offline'),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text(AppStrings.approvalReject));
      await tester.pumpAndSettle();

      expect(repository.lastDecision, isNull);
      expect(find.text(AppStrings.approvalNoteMissing), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Lembur tidak sesuai.');
      await tester.tap(find.text(AppStrings.approvalReject));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.approvalRejectConfirmTitle), findsOneWidget);

      await tester.tap(find.text(AppStrings.approvalRejectConfirmAction));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(repository.lastDecision, 'reject');
      expect(repository.lastNote, 'Lembur tidak sesuai.');
    });

    testWidgets('cancelling the reject confirmation sends nothing', (
      tester,
    ) async {
      final preview = _pendingOvertime();
      final repository = FakeApprovalRepository(overtime: [preview]);

      await tester.pumpWidget(
        _routedApp(
          repository: repository,
          detail: OvertimeApprovalDetailPage(
            documentId: preview.documentId,
            preview: preview,
          ),
          overrides: [
            overtimeDetailProvider.overrideWith(
              (ref, id) async => throw StateError('offline'),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text(AppStrings.approvalReject));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.approvalNoteMissing), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Lembur tidak sesuai.');
      await tester.tap(find.text(AppStrings.approvalReject));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.approvalRejectConfirmTitle), findsOneWidget);

      await tester.tap(find.text(AppStrings.approvalCancel));
      await tester.pumpAndSettle();

      expect(repository.lastDecision, isNull);
      expect(find.text(AppStrings.approvalRejectConfirmTitle), findsNothing);
    });
  });

  group('attendance detail', () {
    testWidgets('shows the detail and approves', (tester) async {
      final preview = _pendingAttendance();
      final repository = FakeApprovalRepository(
        attendance: [preview],
        attendanceDetailValue: AttendanceRequest(
          id: preview.documentId,
          reason: preview.reason,
          jamMasuk: preview.jamMasuk,
          jamKeluar: preview.jamKeluar,
          lokasiMasuk: preview.lokasiMasuk,
          lokasiKeluar: preview.lokasiKeluar,
          catatanMasuk: preview.catatanMasuk,
          catatanKeluar: preview.catatanKeluar,
          submittedAt: preview.submittedAt,
        ),
      );

      await tester.pumpWidget(
        _routedApp(
          repository: repository,
          detail: AttendanceApprovalDetailPage(
            documentId: preview.documentId,
            preview: preview,
          ),
          overrides: [
            attendanceApprovalDetailProvider.overrideWith(
              (ref, id) async => AttendanceApprovalDetail(
                request: AttendanceRequest(
                  id: preview.documentId,
                  reason: preview.reason,
                  jamMasuk: preview.jamMasuk,
                  jamKeluar: preview.jamKeluar,
                  lokasiMasuk: preview.lokasiMasuk,
                  lokasiKeluar: preview.lokasiKeluar,
                  catatanMasuk: preview.catatanMasuk,
                  catatanKeluar: preview.catatanKeluar,
                  submittedAt: preview.submittedAt,
                ),
                approvals: const [],
              ),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.attendanceFallbackTitle), findsOneWidget);
      expect(find.text('Sari Wulandari'), findsOneWidget);
      expect(find.text(AppStrings.attendanceInfoSection), findsOneWidget);
      expect(find.text(AppStrings.attendanceClockInLabel), findsOneWidget);
      expect(find.text(AppStrings.attendanceNoteInLabel), findsOneWidget);
      expect(find.text('Lupa tap'), findsOneWidget);
      expect(find.text(AppStrings.attendanceClockOutLabel), findsOneWidget);
      expect(find.text(AppStrings.attendanceNoteOutLabel), findsNothing);
      expect(find.text('08:00 WIB'), findsOneWidget);

      await tester.tap(find.text(AppStrings.approvalApprove));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.approvalApproveConfirmTitle), findsOneWidget);

      await tester.tap(find.text(AppStrings.approvalApproveConfirmAction));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(repository.lastDecision, 'approve');
      expect(repository.lastHistoryId, 'h-at');
    });
  });
}
