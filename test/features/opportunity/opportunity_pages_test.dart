import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hr_app/app/router/routes.dart';
import 'package:hr_app/app/theme/app_theme.dart';
import 'package:hr_app/core/l10n/app_strings.dart';
import 'package:hr_app/features/opportunity/data/repositories/opportunity_repository_impl.dart';
import 'package:hr_app/features/opportunity/opportunity_providers.dart';
import 'package:hr_app/features/opportunity/presentation/pages/opportunity_contact_create_page.dart';
import 'package:hr_app/features/opportunity/presentation/pages/opportunity_create_page.dart';
import 'package:hr_app/features/opportunity/presentation/pages/opportunity_history_page.dart';
import 'package:hr_app/features/opportunity/presentation/pages/opportunity_partner_create_page.dart';
import 'package:hr_app/features/opportunity/presentation/widgets/opportunity_form_fields.dart';
import 'package:hr_app/features/opportunity/presentation/widgets/opportunity_widgets.dart';

Widget _app(Widget child, InMemoryOpportunityRepository repository) {
  return ProviderScope(
    overrides: [opportunityRepositoryProvider.overrideWithValue(repository)],
    child: MaterialApp(
      theme: AppTheme.light,
      debugShowCheckedModeBanner: false,
      home: child,
    ),
  );
}

Widget _routedApp(InMemoryOpportunityRepository repository) {
  final router = GoRouter(
    initialLocation: Routes.opportunity,
    routes: [
      GoRoute(
        path: Routes.opportunity,
        builder: (_, _) => const OpportunityHistoryPage(),
        routes: [
          GoRoute(
            path: Routes.opportunityCreateSegment,
            builder: (_, _) => const OpportunityCreatePage(),
            routes: [
              GoRoute(
                path: Routes.opportunityPartnerCreateSegment,
                builder: (_, _) => const OpportunityPartnerCreatePage(),
              ),
              GoRoute(
                path: Routes.opportunityContactCreateSegment,
                builder: (_, state) {
                  final extra = state.extra;
                  return OpportunityContactCreatePage(
                    initialPartner: extra is String ? extra : null,
                  );
                },
              ),
            ],
          ),
        ],
      ),
    ],
  );

  return ProviderScope(
    overrides: [opportunityRepositoryProvider.overrideWithValue(repository)],
    child: MaterialApp.router(
      theme: AppTheme.light,
      debugShowCheckedModeBanner: false,
      routerConfig: router,
    ),
  );
}

Future<void> _openCreate(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.add_rounded));
  await tester.pumpAndSettle();
}

Future<void> _pickFromSheet(
  WidgetTester tester,
  String fieldText,
  String option,
) async {
  await tester.tap(find.text(fieldText));
  await tester.pumpAndSettle();
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}

/// Taps the field's trailing blue "add" button, not the history FAB.
Future<void> _tapAddOn(WidgetTester tester, String hint) async {
  final field = find.ancestor(
    of: find.text(hint),
    matching: find.byType(OpportunitySearchField),
  );
  await tester.tap(
    find.descendant(of: field, matching: find.byIcon(Icons.add_rounded)),
  );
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

  group('opportunity history', () {
    testWidgets('renders the current-month cards with rupiah amounts', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(414 * 3, 1400 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _app(const OpportunityHistoryPage(), InMemoryOpportunityRepository()),
      );
      await tester.pumpAndSettle();

      expect(find.byType(OpportunityCard), findsNWidgets(4));
      expect(find.text('PLG-0012'), findsOneWidget);
      expect(find.text('Pengadaan meja kantor'), findsOneWidget);
      expect(find.text('PT Sinar Abadi'), findsOneWidget);
      // The history card drops the space in `Rp45,000,000`.
      expect(find.text('Rp45,000,000'), findsOneWidget);
      expect(find.text('Rp18,500,000'), findsOneWidget);
      expect(find.text('8 Des 2026'), findsOneWidget);
      expect(
        find.text(AppStrings.formatMonthYearLong(DateTime(2026, 12))),
        findsWidgets,
      );
    });

    testWidgets('filters by status', (tester) async {
      tester.view.physicalSize = const Size(414 * 3, 1400 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _app(const OpportunityHistoryPage(), InMemoryOpportunityRepository()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text(AppStrings.opportunityStatusAll));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.opportunityStatusWon).last);
      await tester.pumpAndSettle();

      expect(find.byType(OpportunityCard), findsNWidgets(2));
      expect(find.text('PLG-0012'), findsOneWidget);
      expect(find.text('PLG-0010'), findsOneWidget);
      expect(find.text('PLG-0009'), findsNothing);
      // The filter box now shows the chosen status.
      expect(find.text(AppStrings.opportunityStatusWon), findsWidgets);
    });

    testWidgets('switches the period to the previous month', (tester) async {
      tester.view.physicalSize = const Size(414 * 3, 1400 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _app(const OpportunityHistoryPage(), InMemoryOpportunityRepository()),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.text(AppStrings.formatMonthYearLong(DateTime(2026, 12))),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.monthName(11)));
      await tester.pumpAndSettle();

      expect(find.byType(OpportunityCard), findsNWidgets(2));
      expect(find.text('PLG-0008'), findsOneWidget);
      expect(find.text('PLG-0007'), findsOneWidget);
      expect(find.text('PLG-0012'), findsNothing);
    });

    testWidgets('searches by partner name', (tester) async {
      tester.view.physicalSize = const Size(414 * 3, 1400 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _app(const OpportunityHistoryPage(), InMemoryOpportunityRepository()),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'ruang kreatif');
      await tester.pump();

      expect(find.byType(OpportunityCard), findsOneWidget);
      expect(find.text('PLG-0011'), findsOneWidget);
      expect(find.text(AppStrings.opportunityEmpty), findsNothing);
    });

    testWidgets('shows the empty state when nothing matches', (tester) async {
      tester.view.physicalSize = const Size(414 * 3, 1400 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _app(const OpportunityHistoryPage(), InMemoryOpportunityRepository()),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'tidak ada');
      await tester.pump();

      expect(find.byType(OpportunityCard), findsNothing);
      expect(find.text(AppStrings.opportunityEmpty), findsOneWidget);
    });
  });

  group('opportunity create', () {
    testWidgets('requires the mandatory fields', (tester) async {
      tester.view.physicalSize = const Size(414 * 3, 1400 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final repository = InMemoryOpportunityRepository();
      await tester.pumpWidget(_routedApp(repository));
      await tester.pumpAndSettle();
      await _openCreate(tester);

      await tester.tap(find.text(AppStrings.opportunitySave));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.opportunityRequired), findsOneWidget);
      expect(await repository.history(), hasLength(6));
    });

    testWidgets('saves a draft and returns it to the history', (tester) async {
      tester.view.physicalSize = const Size(414 * 3, 1400 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final repository = InMemoryOpportunityRepository();
      await tester.pumpWidget(_routedApp(repository));
      await tester.pumpAndSettle();
      await _openCreate(tester);

      await tester.enterText(
        find.byType(TextField).first,
        'Instalasi jaringan kantor',
      );
      await _pickFromSheet(
        tester,
        AppStrings.opportunityPartnerHint,
        'PT Sinar Abadi',
      );
      await _pickFromSheet(
        tester,
        AppStrings.opportunityContactHint,
        'Andi Wijaya',
      );

      await tester.ensureVisible(find.text(AppStrings.opportunityStatusHint));
      await tester.pumpAndSettle();
      await _pickFromSheet(
        tester,
        AppStrings.opportunityStatusHint,
        AppStrings.opportunityStatusWon,
      );

      await tester.ensureVisible(
        find.text(AppStrings.opportunityDatePlaceholder),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.opportunityDatePlaceholder));
      await tester.pumpAndSettle();
      await tester.tap(find.text('${DateTime.now().day}'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text(AppStrings.opportunityRevenueHint));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byWidgetPredicate(
          (widget) =>
              widget is TextField &&
              widget.decoration?.hintText == AppStrings.opportunityRevenueHint,
        ),
        '45000000',
      );
      await tester.pump();
      expect(find.text('45,000,000'), findsOneWidget);

      await tester.tap(find.text(AppStrings.opportunitySave));
      await tester.pumpAndSettle();

      final rows = await repository.history();
      expect(rows, hasLength(7));
      expect(rows.first.code, 'PLG-0013');
      expect(rows.first.name, 'Instalasi jaringan kantor');
      expect(rows.first.status.name, 'won');
      expect(rows.first.estimatedRevenue, 45000000);
      // The fixture PLG-0012 and the new draft share the same amount.
      expect(find.text('Rp45,000,000'), findsNWidgets(2));

      expect(find.text(AppStrings.opportunitySaved), findsOneWidget);
      expect(find.text('Instalasi jaringan kantor'), findsOneWidget);
      expect(find.byType(OpportunityCard), findsNWidgets(5));
    });

    testWidgets('selects a partner created from the sub-form', (tester) async {
      tester.view.physicalSize = const Size(414 * 3, 1400 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final repository = InMemoryOpportunityRepository();
      await tester.pumpWidget(_routedApp(repository));
      await tester.pumpAndSettle();
      await _openCreate(tester);

      await _tapAddOn(tester, AppStrings.opportunityPartnerHint);
      expect(
        find.text(AppStrings.opportunityPartnerCreateTitle),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextField).first, 'PT Karya Baru');
      await tester.enterText(find.byType(TextField).at(1), 'MIT-0190');
      await _pickFromSheet(
        tester,
        AppStrings.opportunityPartnerCategoryHint,
        'Supplier',
      );
      await tester.tap(find.text(AppStrings.opportunitySave));
      await tester.pumpAndSettle();

      // Back on the draft, with the new partner already selected.
      expect(find.text('PT Karya Baru'), findsOneWidget);
      expect(find.text(AppStrings.opportunityPartnerHint), findsNothing);
      expect((await repository.partners()).last.name, 'PT Karya Baru');
    });

    testWidgets('preselects the partner when adding a contact', (tester) async {
      tester.view.physicalSize = const Size(414 * 3, 1400 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final repository = InMemoryOpportunityRepository();
      await tester.pumpWidget(_routedApp(repository));
      await tester.pumpAndSettle();
      await _openCreate(tester);

      await _pickFromSheet(
        tester,
        AppStrings.opportunityPartnerHint,
        'PT Sinar Abadi',
      );
      await _tapAddOn(tester, AppStrings.opportunityContactHint);
      expect(find.byType(OpportunityContactCreatePage), findsOneWidget);

      // The contact form opens on the partner already chosen for the draft.
      expect(find.text('PT Sinar Abadi'), findsOneWidget);
      expect(find.text(AppStrings.opportunityContactPartnerHint), findsNothing);

      await tester.enterText(find.byType(TextField).first, 'Dewi Anggraini');
      await tester.enterText(find.byType(TextField).at(1), 'Staf Pengadaan');
      await tester.tap(find.text(AppStrings.opportunitySave));
      await tester.pumpAndSettle();

      expect(find.text('Dewi Anggraini'), findsOneWidget);
      expect(find.text(AppStrings.opportunityContactHint), findsNothing);
      expect((await repository.contacts()).last.name, 'Dewi Anggraini');
      expect((await repository.contacts()).last.partnerName, 'PT Sinar Abadi');
    });
  });
}
