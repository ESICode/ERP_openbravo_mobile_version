import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/app/providers.dart';
import 'package:hr_app/app/theme/app_palette.dart';
import 'package:hr_app/app/theme/app_theme.dart';
import 'package:hr_app/core/l10n/app_strings.dart';
import 'package:hr_app/core/storage/app_database.dart';
import 'package:hr_app/features/auth/domain/entities/auth_session.dart';
import 'package:hr_app/features/auth/presentation/state/auth_controller.dart';
import 'package:hr_app/features/payroll/payroll_providers.dart';
import 'package:hr_app/features/payroll/presentation/pages/payslip_detail_page.dart';
import 'package:hr_app/features/payroll/presentation/pages/payslip_page.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _SignedInAuth extends AuthController {
  @override
  Future<AuthSession?> build() async => const AuthSession(
    userId: '1',
    username: 'jovi@edifly-si.com',
    displayName: 'Jovi',
  );
}

late Database _db;
late AppDatabase _appDatabase;

Widget _app(Widget child, {String password = 'rahasia123'}) {
  return ProviderScope(
    overrides: [
      authControllerProvider.overrideWith(_SignedInAuth.new),
      appDatabaseProvider.overrideWithValue(_appDatabase),
      payslipPasswordVerifierProvider.overrideWithValue(
        (value) async => value == password
            ? PayslipPasswordResult.valid
            : PayslipPasswordResult.invalid,
      ),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      debugShowCheckedModeBanner: false,
      home: child,
    ),
  );
}

void main() {
  setUpAll(sqfliteFfiInit);

  setUp(() async {
    _db = await databaseFactoryFfiNoIsolate.openDatabase(
      inMemoryDatabasePath,
    );
    await AppDatabase.createSchema(_db);
    _appDatabase = AppDatabase(opener: () async => _db);
  });

  tearDown(() => _db.close());

  testWidgets('history is locked until the password is confirmed', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(const PayslipPage()));
    await tester.pumpAndSettle();

    // The gate replaces the history until the password is verified.
    expect(find.text(AppStrings.payslipPasswordTitle), findsOneWidget);
    expect(find.text(AppStrings.payslipHistoryTitle), findsNothing);
    expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'salah');
    await tester.tap(
      find.widgetWithText(FilledButton, AppStrings.payslipPasswordConfirm),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.payslipPasswordWrong), findsOneWidget);
    expect(find.text(AppStrings.payslipHistoryTitle), findsNothing);

    await tester.enterText(find.byType(TextField), 'rahasia123');
    await tester.tap(
      find.widgetWithText(FilledButton, AppStrings.payslipPasswordConfirm),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.payslipHistoryTitle), findsOneWidget);
    expect(find.text('SLP-2026-10-2601002'), findsOneWidget);
    expect(find.text('Rp 7,850,000'), findsOneWidget);
    expect(find.text(AppStrings.payslipPasswordTitle), findsNothing);
  });

  testWidgets('empty password keeps the gate open', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(const PayslipPage()));
    await tester.pumpAndSettle();

    await tester.tap(
      find.widgetWithText(FilledButton, AppStrings.payslipPasswordConfirm),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.payslipPasswordRequired), findsOneWidget);
    expect(find.text(AppStrings.payslipHistoryTitle), findsNothing);
  });

  testWidgets('detail renders the dummy payslip sections', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(const PayslipDetailPage(id: 'SLP-2026-10-2601002')),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.payslipDetailTitle), findsOneWidget);
    expect(find.text('7,850,000'), findsWidgets);
    expect(find.text('Gaji Pokok'), findsOneWidget);
    expect(find.text('BPJS Ketenagakerjaan'), findsOneWidget);
    expect(find.text(AppStrings.payslipDownload), findsOneWidget);
  });

  testWidgets('detail groups each section and left-aligns the amounts', (
    tester,
  ) async {
    // A wider phone keeps the test font from clamping every label column to the
    // same width, so the section-specific colon positions stay observable.
    tester.view.physicalSize = const Size(1440, 3000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(const PayslipDetailPage(id: 'SLP-2026-10-2601002')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Rp.'), findsWidgets);

    final colons = find.text(':');
    expect(colons, findsNWidgets(8));
    final gajiPokokColon = tester.getTopLeft(colons.at(0)).dx;
    final komunikasiColon = tester.getTopLeft(colons.at(1)).dx;
    final lemburColon = tester.getTopLeft(colons.at(2)).dx;
    final pendapatanTotalColon = tester.getTopLeft(colons.at(3)).dx;
    final bpjsTkColon = tester.getTopLeft(colons.at(4)).dx;
    final bpjsKesColon = tester.getTopLeft(colons.at(5)).dx;
    final ppnColon = tester.getTopLeft(colons.at(6)).dx;
    final potonganTotalColon = tester.getTopLeft(colons.at(7)).dx;

    // Every Pendapatan item shares one colon column.
    expect(komunikasiColon, gajiPokokColon);
    expect(lemburColon, gajiPokokColon);

    // Potongan has its own, wider column because of the long BPJS label...
    expect(bpjsKesColon, bpjsTkColon);
    expect(ppnColon, bpjsTkColon);
    expect(bpjsTkColon, greaterThan(gajiPokokColon));

    // ...but both totals stay on the shared base column.
    expect(potonganTotalColon, pendapatanTotalColon);
    expect(potonganTotalColon, lessThan(bpjsTkColon));

    // Grouped labels are indented under their heading.
    expect(
      tester.getTopLeft(find.text('Komunikasi')).dx,
      greaterThan(tester.getTopLeft(find.text('Lembur')).dx),
    );
    expect(
      tester.getTopLeft(find.text('PPN')).dx,
      greaterThan(tester.getTopLeft(find.text('Potongan')).dx),
    );

    // Amounts begin on the same x in both sections (left-aligned).
    expect(
      tester.getTopLeft(find.text('7,000,000')).dx,
      tester.getTopLeft(find.text('250,000')).dx,
    );
    expect(
      tester.getTopLeft(find.text('7,000,000')).dx,
      tester.getTopLeft(find.text('200,000')).dx,
    );

    // Section headings are dark ink, not the muted row colour.
    expect(
      tester.widget<Text>(find.text('Pendapatan')).style?.color,
      AppPalette.ink,
    );
  });

  testWidgets('detail reports a missing payslip', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(const PayslipDetailPage(id: 'unknown')));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.payslipNotFound), findsOneWidget);
    expect(find.text(AppStrings.payslipDownload), findsNothing);
  });
}
