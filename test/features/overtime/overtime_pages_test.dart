import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hr_app/app/router/routes.dart';
import 'package:hr_app/app/theme/app_palette.dart';
import 'package:hr_app/app/theme/app_theme.dart';
import 'package:hr_app/core/error/failure.dart';
import 'package:hr_app/core/l10n/app_strings.dart';
import 'package:hr_app/features/auth/domain/entities/auth_session.dart';
import 'package:hr_app/features/auth/presentation/state/auth_controller.dart';
import 'package:hr_app/features/overtime/domain/entities/overtime_request.dart';
import 'package:hr_app/features/overtime/overtime_providers.dart';
import 'package:hr_app/features/overtime/presentation/pages/overtime_create_page.dart';
import 'package:hr_app/features/overtime/presentation/pages/overtime_detail_page.dart';
import 'package:hr_app/features/overtime/presentation/pages/overtime_page.dart';
import 'package:hr_app/features/overtime/presentation/widgets/overtime_form_fields.dart';
import 'package:hr_app/features/overtime/presentation/widgets/overtime_widgets.dart';

import 'fake_overtime_repository.dart';

class _SignedInAuth extends AuthController {
  @override
  Future<AuthSession?> build() async => const AuthSession(
    userId: '1',
    username: 'jovi@edifly-si.com',
    displayName: 'Jovi',
  );
}

OvertimeRequest _request({
  String id = 'overtime-1',
  OvertimeStatus status = OvertimeStatus.pending,
  String title = 'Lembur Closing Laporan Bulanan',
  String ownerId = '1',
  List<OvertimeAttachment> attachments = const [],
}) {
  return OvertimeRequest(
    id: id,
    status: status,
    date: DateTime(2026, 11, 26),
    title: title,
    duration: const Duration(hours: 2, minutes: 30),
    breakDuration: Duration.zero,
    afterWorkDuration: const Duration(hours: 2, minutes: 30),
    afterBreakDuration: Duration.zero,
    beforeWorkDuration: Duration.zero,
    beforeBreakDuration: Duration.zero,
    reason: 'Mengerjakan closing laporan bulanan',
    submittedAt: DateTime(2026, 11, 25, 9, 15),
    attachments: attachments,
    ownerId: ownerId,
  );
}

Widget _app(Widget child, FakeOvertimeRepository repository) {
  return ProviderScope(
    overrides: [
      authControllerProvider.overrideWith(_SignedInAuth.new),
      overtimeRepositoryProvider.overrideWithValue(repository),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      debugShowCheckedModeBanner: false,
      home: child,
    ),
  );
}

void _usePhone(WidgetTester tester, {double height = 894}) {
  tester.view.physicalSize = Size(414 * 3, height * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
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

  group('overtime list', () {
    testWidgets('renders the requests returned by the API', (tester) async {
      _usePhone(tester);
      final repository = FakeOvertimeRepository(
        requests: [
          _request(),
          _request(id: 'overtime-2', status: OvertimeStatus.approved),
        ],
      );

      await tester.pumpWidget(_app(const OvertimePage(), repository));
      await tester.pumpAndSettle();

      final now = DateTime.now();
      expect(repository.lastMonth, DateTime(now.year, now.month));
      expect(repository.lastStatus, isNull);
      expect(find.byType(OvertimeCard), findsNWidgets(2));
      // The card shows the document title, not the free-text reason.
      expect(find.text('Lembur Closing Laporan Bulanan'), findsNWidgets(2));
      expect(find.text('Mengerjakan closing laporan bulanan'), findsNothing);
      expect(find.text('02 Jam 30 Menit'), findsNWidgets(2));
      expect(find.text(AppStrings.leaveApprovalPending), findsOneWidget);
      expect(find.text(AppStrings.tryAgain), findsNothing);
    });

    testWidgets('sends the selected status filter to the API', (tester) async {
      _usePhone(tester);
      final repository = FakeOvertimeRepository();

      await tester.pumpWidget(_app(const OvertimePage(), repository));
      await tester.pumpAndSettle();

      await tester.tap(find.text(AppStrings.leaveStatusAll));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(PopupMenuItem<OvertimeStatusFilter>, 'Disetujui'),
      );
      await tester.pumpAndSettle();

      expect(repository.lastStatus, OvertimeStatus.approved);
    });

    testWidgets('shows the error state for a failed load', (tester) async {
      _usePhone(tester);
      final repository = FakeOvertimeRepository(
        failure: const FormatException(),
      );

      await tester.pumpWidget(_app(const OvertimePage(), repository));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.unknown), findsOneWidget);
      expect(find.text(AppStrings.tryAgain), findsOneWidget);
    });

    testWidgets('returns to the current month after a successful create', (
      tester,
    ) async {
      _usePhone(tester);
      final now = DateTime.now();
      final current = DateTime(now.year, now.month);
      final previous = DateTime(now.year, now.month - 1);
      final rows = <OvertimeRequest>[_request(id: 'overtime-existing')];
      final repository = FakeOvertimeRepository(requests: rows);
      final router = GoRouter(
        initialLocation: Routes.overtime,
        routes: [
          GoRoute(
            path: Routes.overtime,
            builder: (_, _) => const OvertimePage(),
            routes: [
              GoRoute(
                path: Routes.overtimeCreateSegment,
                builder: (context, _) {
                  final created = OvertimeRequest(
                    id: 'overtime-new',
                    status: OvertimeStatus.pending,
                    date: DateTime(now.year, now.month, 26),
                    title: 'Lembur baru',
                    duration: const Duration(hours: 2),
                    breakDuration: Duration.zero,
                    afterWorkDuration: const Duration(hours: 2),
                    afterBreakDuration: Duration.zero,
                    beforeWorkDuration: Duration.zero,
                    beforeBreakDuration: Duration.zero,
                    reason: 'Pekerjaan baru.',
                    submittedAt: DateTime(now.year, now.month, 25),
                    ownerId: '1',
                  );
                  return Scaffold(
                    body: Center(
                      child: TextButton(
                        onPressed: () => context.pop((
                          request: created,
                          month: DateTime(
                            created.date.year,
                            created.date.month,
                          ),
                          message: '',
                        )),
                        child: const Text('finish-create'),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(_SignedInAuth.new),
            overtimeRepositoryProvider.overrideWithValue(repository),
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

      // Stands in for the row the API returns after a successful submit.
      rows.add(
        OvertimeRequest(
          id: 'overtime-new',
          status: OvertimeStatus.pending,
          date: DateTime(now.year, now.month, 26),
          title: 'Lembur baru',
          duration: const Duration(hours: 2),
          breakDuration: Duration.zero,
          afterWorkDuration: const Duration(hours: 2),
          afterBreakDuration: Duration.zero,
          beforeWorkDuration: Duration.zero,
          beforeBreakDuration: Duration.zero,
          reason: 'Pekerjaan baru.',
          submittedAt: DateTime(now.year, now.month, 25),
          ownerId: '1',
        ),
      );

      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('finish-create'));
      await tester.pumpAndSettle();

      // The form returned the created request, but the list inserts it in
      // memory without refetching and snaps back to the current month.
      expect(repository.myRequestLoads, 1);
      expect(repository.lastMonth, current);
      expect(find.text('Lembur baru'), findsOneWidget);
      expect(find.text(AppStrings.formatMonthYearLong(current)), findsWidgets);
      expect(find.text(AppStrings.formatMonthYearLong(previous)), findsNothing);
    });
  });

  group('overtime detail', () {
    testWidgets('shows the information, approvals and attachments', (
      tester,
    ) async {
      _usePhone(tester);
      final request = _request(
        status: OvertimeStatus.approved,
        attachments: const [
          OvertimeAttachment(
            name: 'Dokumen output design fitur cuti',
            mimeType: 'application/pdf',
            sizeBytes: 245760,
          ),
        ],
      );
      final repository = FakeOvertimeRepository(
        detailValue: request,
        approvals: [
          OvertimeApproval(
            approverName: 'Sambal Mitra',
            status: OvertimeStatus.approved,
            decidedAt: DateTime(2026, 11, 28, 10),
          ),
        ],
      );

      await tester.pumpWidget(
        _app(OvertimeDetailPage(id: request.id), repository),
      );
      await tester.pumpAndSettle();

      expect(repository.lastDetailId, request.id);
      expect(find.text('Pengajuan lembur'), findsOneWidget);
      expect(find.text('Informasi pengajuan'), findsOneWidget);
      expect(find.text('Tanggal'), findsOneWidget);
      expect(find.text('Setelah sift'), findsOneWidget);
      expect(find.text('Sebelum sift'), findsNothing);
      expect(find.text('Istirahat'), findsOneWidget);
      expect(find.text(AppStrings.overtimeTitleLabel), findsOneWidget);
      expect(find.text('Lembur Closing Laporan Bulanan'), findsOneWidget);
      expect(find.text('Alasan lembur'), findsOneWidget);
      expect(find.text('02 Jam 30 Menit'), findsOneWidget);
      // The API reports no break and no before-schedule overtime. The whole
      // before-schedule block is hidden; the empty break shows a dash.
      expect(find.text('-'), findsOneWidget);
      expect(find.text('00 Jam 00 Menit'), findsNothing);
      expect(find.text('Jenis lembur'), findsNothing);
      expect(find.text('Persetujuan pengajuan'), findsOneWidget);
      expect(find.text('Sambal Mitra'), findsOneWidget);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      expect(
        find.text('Lampiran pendukung (opsional)', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Dokumen output design fitur cuti'), findsOneWidget);
      expect(find.text('Download'), findsOneWidget);
      expect(find.byIcon(Icons.download_rounded), findsOneWidget);

      // The status glyph is larger, but the outer circle keeps its size.
      final check = tester.widget<Icon>(find.byIcon(Icons.check_rounded));
      expect(check.size, 12);
      final badge = find.ancestor(
        of: find.byIcon(Icons.check_rounded),
        matching: find.byType(Container),
      );
      expect(tester.getSize(badge.first), const Size(20, 20));

      // The approver name is the larger line; the decision time follows it.
      final name = tester.widget<Text>(find.text('Sambal Mitra'));
      expect(name.style?.fontSize, 14);

      final decidedAt = DateTime(2026, 11, 28, 10);
      final time = tester.widget<Text>(
        find.text(AppStrings.formatTimeDateShort(decidedAt)),
      );
      expect(time.style?.fontSize, 10.5);
      expect(find.text('10:00 - 28 Nov 2026'), findsOneWidget);
    });

    testWidgets('shows the before-schedule side and the rejection note', (
      tester,
    ) async {
      _usePhone(tester);
      final request = OvertimeRequest(
        id: 'overtime-2',
        status: OvertimeStatus.rejected,
        date: DateTime(2026, 11, 26),
        title: 'Persiapan audit',
        duration: const Duration(hours: 3, minutes: 15),
        breakDuration: const Duration(minutes: 30),
        afterWorkDuration: const Duration(hours: 2),
        afterBreakDuration: const Duration(minutes: 15),
        beforeWorkDuration: const Duration(hours: 1, minutes: 15),
        beforeBreakDuration: const Duration(minutes: 15),
        reason: 'Persiapan audit',
        submittedAt: DateTime(2026, 11, 25, 9, 15),
      );
      const note =
          'Dokumen kurang lengkap. Silahkan lengkapi dan ajukan kembali';
      final repository = FakeOvertimeRepository(
        detailValue: request,
        approvals: [
          OvertimeApproval(
            approverName: 'Sarah Aisyawa',
            status: OvertimeStatus.rejected,
            decidedAt: DateTime(2026, 11, 28, 10),
            note: note,
          ),
        ],
      );

      await tester.pumpWidget(
        _app(OvertimeDetailPage(id: request.id), repository),
      );
      await tester.pumpAndSettle();

      expect(find.text('02 Jam 00 Menit'), findsOneWidget);
      expect(find.text('01 Jam 15 Menit'), findsOneWidget);
      expect(find.text('00 Jam 15 Menit'), findsNWidgets(2));
      expect(find.text('-'), findsNothing);

      // The real note moves to its own block and is not repeated under the row.
      expect(find.text('Catatan'), findsOneWidget);
      expect(find.text(note), findsOneWidget);

      final close = tester.widget<Icon>(find.byIcon(Icons.close_rounded));
      expect(close.size, 12);
    });

    testWidgets('shows the error state for a failed load', (tester) async {
      _usePhone(tester);
      final repository = FakeOvertimeRepository(
        failure: const ServerFailure('Pengajuan lembur tidak ditemukan.'),
      );

      await tester.pumpWidget(
        _app(const OvertimeDetailPage(id: 'overtime-x'), repository),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pengajuan lembur tidak ditemukan.'), findsOneWidget);
      expect(find.text(AppStrings.tryAgain), findsOneWidget);
    });
  });

  group('overtime create', () {
    testWidgets('shows the new duration fields and requires the fields', (
      tester,
    ) async {
      _usePhone(tester, height: 1200);
      final repository = FakeOvertimeRepository();

      await tester.pumpWidget(_app(const OvertimeCreatePage(), repository));
      await tester.pumpAndSettle();

      expect(find.text('Formulir pengajuan lembur'), findsOneWidget);
      expect(find.text(AppStrings.overtimeRequestDateLabel), findsOneWidget);
      expect(find.text(AppStrings.overtimeAfterWorkLabel), findsOneWidget);
      expect(find.text(AppStrings.overtimeBeforeWorkLabel), findsOneWidget);
      expect(find.text(AppStrings.overtimeBreakLabel), findsNWidgets(2));
      expect(find.text('Jenis lembur'), findsNothing);
      expect(find.text(AppStrings.overtimeTitleLabel), findsOneWidget);
      expect(find.text(AppStrings.overtimeTitleHint), findsOneWidget);
      expect(find.text(AppStrings.overtimeReasonLabel), findsOneWidget);
      expect(find.text(AppStrings.overtimeReasonHint), findsOneWidget);
      expect(find.text('00:00'), findsNWidgets(4));

      // Every single-line field shares the same height.
      final dateBox = find.descendant(
        of: find.byType(OvertimeDateField),
        matching: find.byType(Container),
      );
      expect(tester.getSize(dateBox.first).height, 48);
      final boxes = find.byType(OvertimeDurationBox);
      expect(boxes, findsNWidgets(4));
      for (var index = 0; index < 4; index++) {
        expect(tester.getSize(boxes.at(index)).height, 48);
      }

      expect(find.text(AppStrings.overtimeAttachmentSection), findsOneWidget);
      expect(find.text(AppStrings.leaveAttachmentPick), findsOneWidget);
      expect(find.text(AppStrings.overtimeAttachmentTypes), findsOneWidget);
      expect(find.text(AppStrings.overtimeSubmit), findsOneWidget);

      await tester.ensureVisible(find.text(AppStrings.overtimeSubmit));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.overtimeSubmit));
      await tester.pump();
      expect(find.text('Wajib diisi'), findsWidgets);
      expect(repository.createCalls, 0);
    });

    testWidgets('centers the judul lembur hint vertically', (tester) async {
      _usePhone(tester, height: 1103);
      final repository = FakeOvertimeRepository();

      await tester.pumpWidget(_app(const OvertimeCreatePage(), repository));
      await tester.pumpAndSettle();

      final field = find.descendant(
        of: find.byType(OvertimeTextField),
        matching: find.byType(TextField),
      );
      await tester.ensureVisible(field);
      await tester.pumpAndSettle();

      final box = find.ancestor(of: field, matching: find.byType(Container));
      final boxRect = tester.getRect(box.first);
      final hintRect = tester.getRect(find.text(AppStrings.overtimeTitleHint));
      expect(boxRect.height, 48);
      expect((hintRect.center.dy - boxRect.center.dy).abs(), lessThan(1));
    });

    testWidgets('shows one shared unit label per duration wheel', (
      tester,
    ) async {
      _usePhone(tester, height: 1103);
      final repository = FakeOvertimeRepository();

      await tester.pumpWidget(_app(const OvertimeCreatePage(), repository));
      await tester.pumpAndSettle();

      const hours = AppStrings.overtimeHoursUnit;
      const minutes = AppStrings.overtimeMinutesUnit;
      final hoursBefore = find.text(hours).evaluate().length;
      final minutesBefore = find.text(minutes).evaluate().length;

      await tester.ensureVisible(find.byType(OvertimeDurationBox).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(OvertimeDurationBox).first);
      await tester.pumpAndSettle();

      // Each wheel adds exactly one unit label, not one per scrolling row.
      expect(find.text(hours), findsNWidgets(hoursBefore + 1));
      expect(find.text(minutes), findsNWidgets(minutesBefore + 1));
      for (final unit in const [hours, minutes]) {
        expect(
          find.descendant(
            of: find.byType(CupertinoPicker),
            matching: find.text(unit),
          ),
          findsNothing,
        );
      }

      // Blue lines mark each selected row and span the number and its unit.
      for (final unit in const [hours, minutes]) {
        final indicator = find.byKey(ValueKey('overtimeWheelIndicator-$unit'));
        expect(indicator, findsOneWidget);
        final size = tester.getSize(indicator);
        expect(size.height, 44);
        expect(size.width, greaterThan(82));
        final decoration =
            tester.widget<Container>(indicator).decoration! as BoxDecoration;
        final border = decoration.border! as Border;
        expect(border.top.color, AppPalette.accent);
        expect(border.top.width, 2);
        expect(border.bottom.color, AppPalette.accent);
        expect(border.bottom.width, 2);
      }

      await tester.tap(find.text(AppStrings.cancel));
      await tester.pumpAndSettle();
    });

    testWidgets('submits both schedule sides and the selected durations', (
      tester,
    ) async {
      _usePhone(tester, height: 1500);
      final repository = FakeOvertimeRepository();

      await tester.pumpWidget(_app(const OvertimeCreatePage(), repository));
      await tester.pumpAndSettle();

      // Date.
      await tester.tap(find.text(AppStrings.leaveDatePlaceholder));
      await tester.pumpAndSettle();
      await tester.tap(find.text('20'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      // After-schedule work time: 02 hours and 03 minutes.
      await tester.ensureVisible(find.byType(OvertimeDurationBox).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(OvertimeDurationBox).first);
      await tester.pumpAndSettle();
      await tester.drag(
        find.byType(CupertinoPicker).at(0),
        const Offset(0, -88),
      );
      await tester.pumpAndSettle();
      await tester.drag(
        find.byType(CupertinoPicker).at(1),
        const Offset(0, -132),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.overtimePickerSave));
      await tester.pumpAndSettle();
      expect(find.text('02:03'), findsOneWidget);

      // Before-schedule work time: 01 : 00.
      await tester.ensureVisible(find.byType(OvertimeDurationBox).at(2));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(OvertimeDurationBox).at(2));
      await tester.pumpAndSettle();
      await tester.drag(
        find.byType(CupertinoPicker).at(0),
        const Offset(0, -44),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.overtimePickerSave));
      await tester.pumpAndSettle();
      expect(find.text('01:00'), findsOneWidget);

      // Title and reason.
      await tester.enterText(
        find.descendant(
          of: find.byType(OvertimeTextField),
          matching: find.byType(TextField),
        ),
        'Closing laporan bulanan',
      );
      await tester.enterText(
        find.descendant(
          of: find.byType(OvertimeReasonField),
          matching: find.byType(TextField),
        ),
        'Menunggu berkas dari cabang',
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text(AppStrings.overtimeSubmit));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.overtimeSubmit));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(repository.createCalls, 1);
      expect(repository.lastTitle, 'Closing laporan bulanan');
      expect(repository.lastAfterDurationMinutes, 123);
      expect(repository.lastAfterBreakMinutes, 0);
      expect(repository.lastBeforeDurationMinutes, 60);
      expect(repository.lastBeforeBreakMinutes, 0);
      expect(repository.lastReason, 'Menunggu berkas dari cabang');
    });
  });

  testWidgets('attachment field lists every file and removes only that row', (
    tester,
  ) async {
    _usePhone(tester);

    const first = OvertimeAttachment(
      name: 'Dokumen output design fitur cuti',
      mimeType: 'application/pdf',
      sizeBytes: 245760,
    );
    const second = OvertimeAttachment(
      name: 'Bukti lembur.png',
      mimeType: 'image/png',
      sizeBytes: 1024,
    );
    final removed = <OvertimeAttachment>[];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [authControllerProvider.overrideWith(_SignedInAuth.new)],
        child: MaterialApp(
          theme: AppTheme.light,
          debugShowCheckedModeBanner: false,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(24),
              child: OvertimeAttachmentField(
                attachments: [first, second],
                onPick: () {},
                onRemove: removed.add,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Dokumen output design fitur cuti'), findsOneWidget);
    expect(find.text('Bukti lembur.png'), findsOneWidget);
    expect(find.text('Klik untuk upload file Anda'), findsOneWidget);
    expect(find.byIcon(Icons.close_rounded), findsNWidgets(2));

    await tester.tap(find.byIcon(Icons.close_rounded).first);
    await tester.pump();

    expect(removed, [first]);
  });
}
