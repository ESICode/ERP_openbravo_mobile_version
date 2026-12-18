import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hr_app/app/router/routes.dart';
import 'package:hr_app/app/theme/app_theme.dart';
import 'package:hr_app/core/error/failure.dart';
import 'package:hr_app/core/l10n/app_strings.dart';
import 'package:hr_app/features/attendance/attendance_providers.dart';
import 'package:hr_app/features/attendance/domain/entities/attendance_record.dart';
import 'package:hr_app/features/attendance/presentation/pages/attendance_create_page.dart';
import 'package:hr_app/features/attendance/presentation/pages/attendance_page.dart';
import 'package:hr_app/features/attendance/presentation/widgets/attendance_widgets.dart';
import 'package:hr_app/features/auth/domain/entities/auth_session.dart';
import 'package:hr_app/features/auth/presentation/state/auth_controller.dart';

import 'fake_attendance_repository.dart';

const _me = AuthSession(
  userId: '1',
  username: 'jovi@edifly-si.com',
  displayName: 'Jovi',
);

/// Tall phone so every card and form field is built by the lazy list.
void _useTallPhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(414 * 3, 1400 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Widget _app(Widget child, FakeAttendanceRepository repository) {
  return ProviderScope(
    overrides: [
      attendanceRepositoryProvider.overrideWithValue(repository),
      currentSessionProvider.overrideWithValue(_me),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      debugShowCheckedModeBanner: false,
      home: child,
    ),
  );
}

Widget _routedApp(FakeAttendanceRepository repository) {
  final router = GoRouter(
    initialLocation: Routes.attendance,
    routes: [
      GoRoute(
        path: Routes.attendance,
        builder: (_, _) => const AttendancePage(),
        routes: [
          GoRoute(
            path: Routes.attendanceCreateSegment,
            builder: (_, _) => const AttendanceCreatePage(),
          ),
        ],
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      attendanceRepositoryProvider.overrideWithValue(repository),
      currentSessionProvider.overrideWithValue(_me),
    ],
    child: MaterialApp.router(
      theme: AppTheme.light,
      debugShowCheckedModeBanner: false,
      routerConfig: router,
    ),
  );
}

/// A day in the current month, so the list's month guard keeps the row.
DateTime _day(int day) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, day.clamp(1, 28));
}

/// Drags one wheel column by [steps] items (`44` px each).
///
/// A positive [steps] lowers the selected value, a negative one raises it.
Future<void> _scrollWheel(WidgetTester tester, int column, int steps) async {
  await tester.drag(
    find.byType(CupertinoPicker).at(column),
    Offset(0, steps * 44.0),
  );
  await tester.pumpAndSettle();
}

AttendanceRecord _record({
  required String id,
  required AttendanceStatus status,
  int day = 26,
  int hour = 8,
  int minute = 0,
  DateTime? jamKeluar,
  String reason = 'Kendala mesin / aplikasi',
  List<AttendanceAttachment> attachments = const [],
}) {
  final masuk = DateTime(
    _day(day).year,
    _day(day).month,
    _day(day).day,
    hour,
    minute,
  );
  return AttendanceRecord(
    id: id,
    ownerId: '1',
    reason: reason,
    catatanMasuk: reason,
    jamMasuk: masuk,
    jamKeluar: jamKeluar,
    created: masuk,
    status: status,
    attachments: attachments,
  );
}

void main() {
  testWidgets('history renders rows and opens the details sheet', (
    tester,
  ) async {
    _useTallPhone(tester);
    final approvedAt = DateTime(2026, 10, 23, 10, 15);
    final rejectedAt = DateTime(2026, 10, 22, 9, 0);
    final repository = FakeAttendanceRepository(
      records: [
        _record(id: 'att-1', status: AttendanceStatus.pending),
        _record(
          id: 'att-2',
          status: AttendanceStatus.approved,
          day: 23,
          hour: 8,
          minute: 2,
          jamKeluar: DateTime(_day(23).year, _day(23).month, _day(23).day, 17),
        ),
        _record(id: 'att-3', status: AttendanceStatus.rejected, day: 22),
      ],
      history: {
        'att-2': [
          AttendanceApprovalStep(
            id: 'h1',
            action: 'AP',
            notes: 'Disetujui oleh Sambal Mitra',
            actionAt: approvedAt,
            stepLevel: 1,
          ),
        ],
        'att-3': [
          AttendanceApprovalStep(
            id: 'h2',
            action: 'RJ',
            notes: 'Bukti belum sesuai. Silakan ajukan kembali.',
            actionAt: rejectedAt,
            stepLevel: 1,
          ),
        ],
      },
    );

    await tester.pumpWidget(_app(const AttendancePage(), repository));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.attendanceHistoryTitle), findsOneWidget);
    expect(find.text(AppStrings.formatDate(_day(26))), findsOneWidget);
    expect(find.text(AppStrings.formatDate(_day(23))), findsOneWidget);
    expect(find.text(AppStrings.formatDate(_day(22))), findsOneWidget);
    expect(find.text('08:02'), findsOneWidget);
    expect(find.text('17:00'), findsOneWidget);
    expect(find.text(AppStrings.attendanceWaitingFooter), findsOneWidget);
    // Decided rows keep their decision under the clock; approved rows hide the
    // footer and expose the decision in the details sheet.
    expect(
      find.text(AppStrings.attendanceApprovedFooter(approvedAt)),
      findsNothing,
    );
    expect(
      find.text('Bukti belum sesuai. Silakan ajukan kembali.'),
      findsOneWidget,
    );

    await tester.tap(find.text(AppStrings.formatDate(_day(23))));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.attendanceDetailTitle), findsOneWidget);
    expect(
      find.text(AppStrings.attendanceApprovedFooter(approvedAt)),
      findsOneWidget,
    );
    expect(find.text('Kendala mesin / aplikasi'), findsOneWidget);
    await tester.tap(find.byTooltip(AppStrings.cancel));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.formatDate(_day(22))));
    await tester.pumpAndSettle();
    // The card footer and the sheet both carry the rejection note.
    expect(
      find.text('Bukti belum sesuai. Silakan ajukan kembali.'),
      findsNWidgets(2),
    );
    expect(find.text('Kendala mesin / aplikasi'), findsOneWidget);
    await tester.tap(find.byTooltip(AppStrings.cancel));
    await tester.pumpAndSettle();

    // Only approved/rejected rows need the extra history request.
    expect(repository.historyLoads, 2);
  });

  testWidgets('status filter forwards the status and filters rows', (
    tester,
  ) async {
    final repository = FakeAttendanceRepository(
      records: [
        _record(id: 'att-1', status: AttendanceStatus.pending),
        _record(id: 'att-2', status: AttendanceStatus.approved, day: 23),
      ],
      history: {'att-2': const []},
    );

    await tester.pumpWidget(_app(const AttendancePage(), repository));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.leaveStatusAll));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.leaveStatusPending).last);
    await tester.pumpAndSettle();

    expect(repository.lastStatus, AttendanceStatus.pending);
    expect(find.text(AppStrings.formatDate(_day(26))), findsOneWidget);
    expect(find.text(AppStrings.formatDate(_day(23))), findsNothing);
  });

  testWidgets('returns to the current month after a successful create', (
    tester,
  ) async {
    _useTallPhone(tester);
    final now = DateTime.now();
    final current = DateTime(now.year, now.month);
    final previous = DateTime(now.year, now.month - 1);
    final rows = <AttendanceRecord>[
      _record(id: 'att-existing', status: AttendanceStatus.pending),
    ];
    final repository = FakeAttendanceRepository(records: rows);
    final router = GoRouter(
      initialLocation: Routes.attendance,
      routes: [
        GoRoute(
          path: Routes.attendance,
          builder: (_, _) => const AttendancePage(),
          routes: [
            GoRoute(
              path: Routes.attendanceCreateSegment,
              builder: (context, _) {
                final created = _record(
                  id: 'att-new',
                  status: AttendanceStatus.pending,
                );
                return Scaffold(
                  body: Center(
                    child: TextButton(
                      onPressed: () => context.pop((
                        record: created,
                        month: DateTime(
                          created.jamMasuk!.year,
                          created.jamMasuk!.month,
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
          attendanceRepositoryProvider.overrideWithValue(repository),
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
    expect(repository.listLoads, 1);

    // Stands in for the row the API returns after a successful submit.
    rows.add(_record(id: 'att-new', status: AttendanceStatus.pending));

    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('finish-create'));
    await tester.pumpAndSettle();

    // The form returned the created record; the list inserts it in memory
    // without refetching and snaps back to the current month.
    expect(repository.listLoads, 1);
    expect(repository.lastMonth, current);
    expect(find.text(AppStrings.formatDate(_day(26))), findsNWidgets(2));
    expect(find.text(AppStrings.formatMonthYearLong(current)), findsWidgets);
    expect(find.text(AppStrings.formatMonthYearLong(previous)), findsNothing);
  });

  testWidgets('history shows the empty state', (tester) async {
    final repository = FakeAttendanceRepository();

    await tester.pumpWidget(_app(const AttendancePage(), repository));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.attendanceEmpty), findsOneWidget);
  });

  testWidgets('history shows the failure message and retry', (tester) async {
    final repository = FakeAttendanceRepository(
      listFailure: const ServerFailure('Pengajuan presensi gagal dimuat.'),
    );

    await tester.pumpWidget(_app(const AttendancePage(), repository));
    await tester.pumpAndSettle();

    expect(find.text('Pengajuan presensi gagal dimuat.'), findsOneWidget);
    expect(find.text(AppStrings.tryAgain), findsOneWidget);
  });

  testWidgets('create form requires a date and at least one clock', (
    tester,
  ) async {
    final repository = FakeAttendanceRepository();

    await tester.pumpWidget(_app(const AttendanceCreatePage(), repository));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.attendanceSubmit));
    await tester.pumpAndSettle();

    expect(repository.createCalls, 0);
    // The date is still required; the clocks show the dedicated message.
    expect(find.text(AppStrings.notFilled), findsOneWidget);
    expect(find.text(AppStrings.attendanceClockRequired), findsOneWidget);
  });

  testWidgets('create form submits clocks, reasons and pops back', (
    tester,
  ) async {
    _useTallPhone(tester);
    final created = _record(id: 'att-9', status: AttendanceStatus.pending);
    final repository = FakeAttendanceRepository(
      createResult: AttendanceCreateResult(
        record: created,
        message: 'Pengajuan diterima.',
      ),
    );

    await tester.pumpWidget(_routedApp(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.leaveDatePlaceholder));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(2));
    await tester.enterText(fields.at(0), 'Kendala mesin');
    await tester.enterText(fields.at(1), 'Lupa presensi pulang');

    // Accept the default 08:00 and 17:00 in the two wheel pickers.
    await tester.tap(find.text(AppStrings.attendanceTimePlaceholder).first);
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoPicker), findsNWidgets(2));
    await tester.tap(find.text(AppStrings.pickerSave));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.attendanceTimePlaceholder).first);
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoPicker), findsNWidgets(2));
    await tester.tap(find.text(AppStrings.pickerSave));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.attendanceSubmit));
    await tester.pumpAndSettle();

    expect(repository.createCalls, 1);
    expect(repository.lastJamMasuk?.hour, 8);
    expect(repository.lastJamKeluar?.hour, 17);
    expect(repository.lastReason, 'Kendala mesin');
    expect(repository.lastCatatanMasuk, 'Kendala mesin');
    expect(repository.lastCatatanKeluar, 'Lupa presensi pulang');
    expect(find.text('Pengajuan diterima.'), findsOneWidget);
  });

  testWidgets('submits with only jam masuk filled', (tester) async {
    _useTallPhone(tester);
    final created = _record(id: 'att-10', status: AttendanceStatus.pending);
    final repository = FakeAttendanceRepository(
      createResult: AttendanceCreateResult(
        record: created,
        message: 'Pengajuan diterima.',
      ),
    );

    await tester.pumpWidget(_routedApp(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.leaveDatePlaceholder));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Kendala mesin');

    // Fill only jam masuk; jam pulang is left empty on purpose.
    await tester.tap(find.text(AppStrings.attendanceTimePlaceholder).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.pickerSave));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.attendanceSubmit));
    await tester.pumpAndSettle();

    expect(repository.createCalls, 1);
    expect(repository.lastJamMasuk?.hour, 8);
    expect(repository.lastJamKeluar, isNull);
    expect(repository.lastReason, 'Kendala mesin');
    expect(repository.lastCatatanMasuk, 'Kendala mesin');
    expect(repository.lastCatatanKeluar, '');
    expect(find.text(AppStrings.notFilled), findsNothing);
  });

  testWidgets('submits with only jam pulang filled', (tester) async {
    _useTallPhone(tester);
    final created = _record(id: 'att-11', status: AttendanceStatus.pending);
    final repository = FakeAttendanceRepository(
      createResult: AttendanceCreateResult(
        record: created,
        message: 'Pengajuan diterima.',
      ),
    );

    await tester.pumpWidget(_routedApp(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.leaveDatePlaceholder));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(1), 'Lupa presensi pulang');

    // Fill only jam pulang; jam masuk is left empty on purpose.
    await tester.tap(find.text(AppStrings.attendanceTimePlaceholder).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.pickerSave));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.attendanceSubmit));
    await tester.pumpAndSettle();

    expect(repository.createCalls, 1);
    expect(repository.lastJamMasuk, isNull);
    expect(repository.lastJamKeluar?.hour, 17);
    expect(repository.lastReason, 'Lupa presensi pulang');
    expect(repository.lastCatatanMasuk, '');
    expect(repository.lastCatatanKeluar, 'Lupa presensi pulang');
    expect(find.text(AppStrings.notFilled), findsNothing);
  });

  testWidgets('both clocks empty shows the clock message', (tester) async {
    final repository = FakeAttendanceRepository();

    await tester.pumpWidget(_app(const AttendanceCreatePage(), repository));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.leaveDatePlaceholder));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.attendanceSubmit));
    await tester.pumpAndSettle();

    expect(repository.createCalls, 0);
    expect(find.text(AppStrings.attendanceClockRequired), findsOneWidget);
    expect(find.text(AppStrings.notFilled), findsNothing);
  });

  testWidgets('requires the reason for the filled clock only', (tester) async {
    _useTallPhone(tester);
    final repository = FakeAttendanceRepository();

    await tester.pumpWidget(_app(const AttendanceCreatePage(), repository));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.leaveDatePlaceholder));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    // Fill jam masuk but leave Alasan masuk empty.
    await tester.tap(find.text(AppStrings.attendanceTimePlaceholder).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.pickerSave));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.attendanceSubmit));
    await tester.pumpAndSettle();

    expect(repository.createCalls, 0);
    expect(find.text(AppStrings.notFilled), findsWidgets);
    expect(find.text(AppStrings.attendanceClockRequired), findsNothing);
  });

  testWidgets('detail sheet shows attachments when present', (tester) async {
    _useTallPhone(tester);
    final repository = FakeAttendanceRepository(
      records: [
        _record(
          id: 'att-20',
          status: AttendanceStatus.pending,
          attachments: const [
            AttendanceAttachment(
              name: 'foto_kendala.jpg',
              mimeType: 'image/jpeg',
              url: 'http://api.test/api/files/foto_kendala.jpg',
            ),
          ],
        ),
      ],
    );

    await tester.pumpWidget(_app(const AttendancePage(), repository));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.formatDate(_day(26))));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.attendanceAttachmentSection), findsOneWidget);
    expect(find.text('foto_kendala.jpg'), findsOneWidget);
    expect(find.byIcon(Icons.download_rounded), findsOneWidget);
  });

  testWidgets('card and sheet hide a 00:00 clock', (tester) async {
    _useTallPhone(tester);
    final repository = FakeAttendanceRepository(
      records: [
        _record(
          id: 'att-21',
          status: AttendanceStatus.pending,
          hour: 0,
          minute: 0,
          jamKeluar: DateTime(_day(26).year, _day(26).month, _day(26).day, 17),
        ),
      ],
    );

    await tester.pumpWidget(_app(const AttendancePage(), repository));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.attendanceInPrefix), findsNothing);
    expect(find.text(AppStrings.attendanceOutPrefix), findsOneWidget);

    await tester.tap(find.text(AppStrings.formatDate(_day(26))));
    await tester.pumpAndSettle();

    // The sheet follows the same rule: no clock-in row, but the clock-out row
    // is still there (card + sheet).
    expect(find.text(AppStrings.attendanceInPrefix), findsNothing);
    expect(find.text(AppStrings.attendanceOutPrefix), findsNWidgets(2));
  });

  testWidgets('a 00:00 clock is omitted from the submit', (tester) async {
    _useTallPhone(tester);
    final created = _record(id: 'att-22', status: AttendanceStatus.pending);
    final repository = FakeAttendanceRepository(
      createResult: AttendanceCreateResult(
        record: created,
        message: 'Pengajuan diterima.',
      ),
    );

    await tester.pumpWidget(_routedApp(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.leaveDatePlaceholder));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    // Set jam masuk to 00:00, which the form stores as "not filled".
    await tester.tap(find.text(AppStrings.attendanceTimePlaceholder).first);
    await tester.pumpAndSettle();
    await _scrollWheel(tester, 0, 8);
    await tester.tap(find.text(AppStrings.pickerSave));
    await tester.pumpAndSettle();

    // Accept 17:00 for jam pulang.
    await tester.tap(find.text(AppStrings.attendanceTimePlaceholder).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.pickerSave));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(1), 'Lupa presensi pulang');

    await tester.tap(find.text(AppStrings.attendanceSubmit));
    await tester.pumpAndSettle();

    expect(repository.createCalls, 1);
    expect(repository.lastJamMasuk, isNull);
    expect(repository.lastJamKeluar?.hour, 17);
    expect(repository.lastReason, 'Lupa presensi pulang');
    expect(repository.lastCatatanMasuk, '');
    expect(repository.lastCatatanKeluar, 'Lupa presensi pulang');
    expect(find.text(AppStrings.notFilled), findsNothing);
  });

  testWidgets('a non-zero 00:01 clock still requires its reason', (
    tester,
  ) async {
    _useTallPhone(tester);
    final repository = FakeAttendanceRepository();

    await tester.pumpWidget(_routedApp(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.leaveDatePlaceholder));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.attendanceTimePlaceholder).first);
    await tester.pumpAndSettle();
    await _scrollWheel(tester, 0, 8);
    await _scrollWheel(tester, 1, -1);
    await tester.tap(find.text(AppStrings.pickerSave));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.attendanceSubmit));
    await tester.pumpAndSettle();

    expect(repository.createCalls, 0);
    expect(find.text(AppStrings.notFilled), findsWidgets);
    expect(find.text(AppStrings.attendanceClockRequired), findsNothing);
  });

  testWidgets('attachment field lists and removes photos', (tester) async {
    const attachment = AttendanceAttachment(
      name: 'foto.jpg',
      mimeType: 'image/jpeg',
      sizeBytes: 2048,
    );
    AttendanceAttachment? removed;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: AttendanceAttachmentField(
              attachments: const [attachment],
              onPick: () {},
              onRemove: (value) => removed = value,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.attendanceAttachmentSection), findsOneWidget);
    expect(find.text(AppStrings.attendanceAttachmentTypes), findsOneWidget);
    expect(find.text('foto.jpg'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    expect(removed, attachment);
  });
}
