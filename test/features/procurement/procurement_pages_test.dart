import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hr_app/app/providers.dart';
import 'package:hr_app/app/router/routes.dart';
import 'package:hr_app/app/theme/app_theme.dart';
import 'package:hr_app/core/l10n/app_strings.dart';
import 'package:hr_app/core/storage/app_database.dart';
import 'package:hr_app/features/auth/domain/entities/auth_session.dart';
import 'package:hr_app/features/auth/presentation/state/auth_controller.dart';
import 'package:hr_app/features/procurement/domain/entities/purchase_request.dart';
import 'package:hr_app/features/procurement/presentation/pages/product_picker_page.dart';
import 'package:hr_app/features/procurement/presentation/pages/purchase_date_picker_page.dart';
import 'package:hr_app/features/procurement/presentation/pages/purchase_order_detail_page.dart';
import 'package:hr_app/features/procurement/presentation/pages/purchase_order_page.dart';
import 'package:hr_app/features/procurement/presentation/pages/purchase_request_detail_page.dart';
import 'package:hr_app/features/procurement/presentation/pages/purchase_request_form_page.dart';
import 'package:hr_app/features/procurement/presentation/pages/purchase_request_page.dart';
import 'package:hr_app/features/procurement/presentation/widgets/procurement_widgets.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _me = AuthSession(
  userId: '42',
  username: 'nadia@example.com',
  displayName: 'Nadia Putri',
);

void _useTallPhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(414 * 3, 1400 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Future<Database> _openDatabase() async {
  sqfliteFfiInit();
  final db = await databaseFactoryFfiNoIsolate.openDatabase(
    inMemoryDatabasePath,
  );
  await AppDatabase.createSchema(db);
  return db;
}

GoRouter _router({String initialLocation = Routes.purchaseRequest}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: Routes.purchaseRequest,
        builder: (_, _) => const PurchaseRequestPage(),
        routes: [
          GoRoute(
            path: Routes.purchaseRequestCreateSegment,
            builder: (_, _) => const PurchaseRequestFormPage(),
          ),
          GoRoute(
            path: Routes.purchaseRequestProductsSegment,
            builder: (_, state) => ProductPickerPage(
              initialProductId: state.extra is String
                  ? state.extra! as String
                  : null,
            ),
          ),
          GoRoute(
            path: Routes.purchaseRequestDateSegment,
            builder: (_, state) => PurchaseDatePickerPage(
              initialDate: state.extra is DateTime
                  ? state.extra! as DateTime
                  : null,
            ),
          ),
          GoRoute(
            path: Routes.purchaseRequestDetailSegment,
            builder: (_, state) =>
                PurchaseRequestDetailPage(id: state.pathParameters['id'] ?? ''),
            routes: [
              GoRoute(
                path: Routes.purchaseRequestEditSegment,
                redirect: (_, state) {
                  final extra = state.extra;
                  if (extra is PurchaseRequest) return null;
                  return Routes.purchaseRequestDetailPath(
                    state.pathParameters['id'] ?? '',
                  );
                },
                builder: (_, state) => PurchaseRequestFormPage(
                  initialRequest: state.extra! as PurchaseRequest,
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: Routes.purchaseOrder,
        builder: (_, _) => const PurchaseOrderPage(),
        routes: [
          GoRoute(
            path: Routes.purchaseOrderDetailSegment,
            builder: (_, state) =>
                PurchaseOrderDetailPage(id: state.pathParameters['id'] ?? ''),
          ),
        ],
      ),
    ],
  );
}

Widget _app(AppDatabase database, GoRouter router) {
  return ProviderScope(
    overrides: [
      appDatabaseProvider.overrideWithValue(database),
      currentSessionProvider.overrideWithValue(_me),
    ],
    child: MaterialApp.router(
      theme: AppTheme.light,
      debugShowCheckedModeBanner: false,
      routerConfig: router,
    ),
  );
}

Future<void> _pumpPage(
  WidgetTester tester,
  Database db, {
  String initialLocation = Routes.purchaseRequest,
}) async {
  final router = _router(initialLocation: initialLocation);
  addTearDown(router.dispose);
  await tester.pumpWidget(_app(AppDatabase(opener: () async => db), router));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('purchase request list renders fixtures and filters locally', (
    tester,
  ) async {
    _useTallPhone(tester);
    final db = await _openDatabase();
    addTearDown(db.close);
    await _pumpPage(tester, db);

    expect(find.text(AppStrings.purchaseRequestPageTitle), findsOneWidget);
    expect(find.byType(PurchaseRequestCard), findsNWidgets(3));
    expect(find.text('PR-0024'), findsOneWidget);
    expect(find.text('PR-0023'), findsOneWidget);
    expect(find.text('PR-0022'), findsOneWidget);
    expect(find.text('Perlengkapan ruang rapat'), findsOneWidget);
    expect(find.text('2 produk'), findsOneWidget);
    expect(
      find.text(AppStrings.formatMonthYearLong(DateTime(2026, 12))),
      findsOneWidget,
    );

    // Switching the period to an empty month shows the empty message.
    await tester.tap(
      find.text(AppStrings.formatMonthYearLong(DateTime(2026, 12))),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.monthName(11)));
    await tester.pumpAndSettle();
    expect(find.byType(PurchaseRequestCard), findsNothing);
    expect(find.text(AppStrings.purchaseRequestEmpty), findsOneWidget);

    await tester.tap(
      find.text(AppStrings.formatMonthYearLong(DateTime(2026, 11))),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.monthName(12)));
    await tester.pumpAndSettle();
    expect(find.byType(PurchaseRequestCard), findsNWidgets(3));

    // Search matches the description of one row.
    await tester.enterText(find.byType(TextField), 'Stok kertas');
    await tester.pump();
    expect(find.byType(PurchaseRequestCard), findsOneWidget);
    expect(find.text('PR-0023'), findsOneWidget);
    expect(find.text('PR-0024'), findsNothing);

    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    expect(find.byType(PurchaseRequestCard), findsNWidgets(3));

    // Status filter narrows to drafts only.
    await tester.tap(find.text(AppStrings.purchaseStatusAll));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.purchaseStatusDraft).last);
    await tester.pumpAndSettle();
    expect(find.byType(PurchaseRequestCard), findsOneWidget);
    expect(find.text('PR-0024'), findsOneWidget);
    expect(find.text('PR-0023'), findsNothing);
  });

  testWidgets('create form validates, picks product/date and inserts a row', (
    tester,
  ) async {
    _useTallPhone(tester);
    final db = await _openDatabase();
    addTearDown(db.close);
    await _pumpPage(tester, db);

    await tester.tap(find.text(AppStrings.purchaseRequestCreateButton));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.purchaseRequestCreateTitle), findsOneWidget);

    var fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
    expect(fields[0].controller?.text, 'PR-0025');
    expect(fields[1].controller?.text, 'Nadia Putri');

    // Empty required fields are rejected.
    await tester.tap(find.text(AppStrings.purchaseSaveDraft));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.purchaseRequired), findsOneWidget);

    await tester.enterText(
      find.byType(TextField).at(2),
      'Peralatan rapat baru',
    );
    await tester.enterText(find.byType(TextField).at(3), '3');
    await tester.pump();

    // Pick a product from the seeded master data.
    await tester.tap(
      find.widgetWithText(
        PurchaseTapField,
        AppStrings.purchaseProductPickerSelect,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.purchaseProductPickerTitle), findsOneWidget);
    expect(find.text('Kertas A4 80 gsm'), findsOneWidget);
    await tester.tap(find.text('Kertas A4 80 gsm'));
    await tester.pump();
    await tester.tap(find.text(AppStrings.purchaseProductPickerSelect));
    await tester.pumpAndSettle();
    expect(find.text('Kertas A4 80 gsm'), findsOneWidget);

    // Pick a date from the calendar page.
    await tester.tap(
      find.widgetWithText(PurchaseTapField, AppStrings.purchaseDatePlaceholder),
    );
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.purchaseDatePickerTitle), findsOneWidget);
    final now = DateTime.now();
    await tester.tap(find.text('22'));
    await tester.pump();
    await tester.tap(find.text(AppStrings.purchaseDatePickerSelect));
    await tester.pumpAndSettle();
    final expectedDate = AppStrings.formatDateNumeric(
      DateTime(now.year, now.month, 22),
    );
    expect(find.text(expectedDate), findsOneWidget);

    await tester.tap(find.text(AppStrings.purchaseSaveDraft));
    await tester.pumpAndSettle();

    // The list immediately shows the new card without a loading spinner.
    expect(find.text(AppStrings.purchaseRequestPageTitle), findsOneWidget);
    expect(find.text('Peralatan rapat baru'), findsOneWidget);
    expect(find.text('PR-0025'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text(AppStrings.purchaseRequestSaved), findsOneWidget);
    expect(find.text(AppStrings.formatMonthYearLong(now)), findsOneWidget);
  });

  testWidgets('draft detail edits in place and deletes back to the list', (
    tester,
  ) async {
    _useTallPhone(tester);
    final db = await _openDatabase();
    addTearDown(db.close);
    await _pumpPage(tester, db);

    await tester.tap(find.text('PR-0024'));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.purchaseRequestDetailTitle), findsOneWidget);
    expect(find.text('Perlengkapan ruang rapat'), findsOneWidget);
    expect(
      find.text('Pengadaan perlengkapan untuk ruang rapat lantai 2.'),
      findsOneWidget,
    );
    expect(find.text('Kertas A4 80 gsm'), findsOneWidget);
    expect(find.text('Spidol papan tulis hitam'), findsOneWidget);
    expect(find.text(AppStrings.purchaseEdit), findsOneWidget);
    expect(find.text(AppStrings.purchaseDelete), findsOneWidget);

    await tester.tap(find.text(AppStrings.purchaseEdit));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.purchaseRequestEditTitle), findsOneWidget);
    final fields = tester
        .widgetList<TextField>(find.byType(TextField))
        .toList();
    expect(fields[0].controller?.text, 'PR-0024');
    expect(
      fields[2].controller?.text,
      'Pengadaan perlengkapan untuk ruang rapat lantai 2.',
    );

    await tester.enterText(
      find.byType(TextField).at(2),
      'Deskripsi hasil ubah.',
    );
    await tester.enterText(find.byType(TextField).at(3), '12');
    await tester.pump();
    await tester.tap(find.text(AppStrings.purchaseSaveDraft));
    await tester.pumpAndSettle();

    // The detail reflects the edited values from the shared controller state.
    expect(find.text(AppStrings.purchaseRequestDetailTitle), findsOneWidget);
    expect(find.text('Perlengkapan ruang rapat'), findsOneWidget);
    expect(find.text('Deskripsi hasil ubah.'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    await tester.tap(find.text(AppStrings.purchaseDelete));
    await tester.pumpAndSettle();
    expect(
      find.text(AppStrings.purchaseRequestDeleteConfirmTitle),
      findsOneWidget,
    );
    final dialog = find.byType(AlertDialog);
    await tester.tap(
      find.descendant(
        of: dialog,
        matching: find.text(AppStrings.purchaseDelete),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.purchaseRequestPageTitle), findsOneWidget);
    expect(find.byType(PurchaseRequestCard), findsNWidgets(2));
    expect(find.text('PR-0024'), findsNothing);
    expect(find.text('PR-0023'), findsOneWidget);
    expect(find.text('PR-0022'), findsOneWidget);
    expect(find.text(AppStrings.purchaseRequestDeleted), findsOneWidget);

    // A non-draft request has no edit or delete actions.
    await tester.tap(find.text('PR-0023'));
    await tester.pumpAndSettle();
    expect(find.text('Stok kertas kantor'), findsOneWidget);
    expect(find.text(AppStrings.purchaseEdit), findsNothing);
    expect(find.text(AppStrings.purchaseDelete), findsNothing);
  });

  testWidgets('purchase order list is read-only and searches/filters', (
    tester,
  ) async {
    _useTallPhone(tester);
    final db = await _openDatabase();
    addTearDown(db.close);
    await _pumpPage(tester, db, initialLocation: Routes.purchaseOrder);

    expect(find.text(AppStrings.purchaseOrderPageTitle), findsOneWidget);
    expect(find.byType(PurchaseOrderCard), findsNWidgets(3));
    expect(find.text('PO-0087'), findsOneWidget);
    expect(find.text('PO-0086'), findsOneWidget);
    expect(find.text('PO-0085'), findsOneWidget);
    expect(find.text(AppStrings.purchaseOrderReadOnly), findsOneWidget);
    expect(find.text(AppStrings.purchaseOrderReadOnlyListNote), findsOneWidget);
    expect(find.byType(PurchaseActionBar), findsNothing);
    expect(find.text(AppStrings.purchaseRequestCreateButton), findsNothing);

    await tester.enterText(find.byType(TextField), 'Sumber');
    await tester.pump();
    expect(find.byType(PurchaseOrderCard), findsOneWidget);
    expect(find.text('PO-0086'), findsOneWidget);
    expect(find.text('PO-0087'), findsNothing);

    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    expect(find.byType(PurchaseOrderCard), findsNWidgets(3));

    await tester.tap(find.text(AppStrings.purchaseStatusAll));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.purchaseStatusCancelled).last);
    await tester.pumpAndSettle();
    expect(find.byType(PurchaseOrderCard), findsOneWidget);
    expect(find.text('PO-0085'), findsOneWidget);
  });

  testWidgets('purchase order detail shows every section without actions', (
    tester,
  ) async {
    _useTallPhone(tester);
    final db = await _openDatabase();
    addTearDown(db.close);
    await _pumpPage(tester, db, initialLocation: Routes.purchaseOrder);

    await tester.tap(find.text('PO-0087'));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.purchaseOrderDetailTitle), findsOneWidget);
    expect(find.text('PT Mitra Perlengkapan'), findsNWidgets(2));
    expect(
      find.text(AppStrings.formatDate(DateTime(2026, 12, 17))),
      findsOneWidget,
    );
    expect(
      find.text(AppStrings.formatDate(DateTime(2026, 12, 21))),
      findsOneWidget,
    );
    expect(find.text('Kertas A4 80 gsm'), findsOneWidget);
    expect(find.text('Toner printer 85A'), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
    // Line number 20 and the quantity of the first line are both 20.
    expect(find.text('20'), findsNWidgets(2));
    expect(find.text('4'), findsOneWidget);
    expect(find.text(AppStrings.purchaseOrderReadOnly), findsOneWidget);
    expect(
      find.text(AppStrings.purchaseOrderReadOnlyDetailNote),
      findsOneWidget,
    );
    expect(find.byType(PurchaseActionBar), findsNothing);
    expect(find.text(AppStrings.purchaseEdit), findsNothing);
    expect(find.text(AppStrings.purchaseDelete), findsNothing);
  });
}
