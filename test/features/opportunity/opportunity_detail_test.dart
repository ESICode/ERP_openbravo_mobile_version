import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hr_app/app/router/routes.dart';
import 'package:hr_app/app/theme/app_theme.dart';
import 'package:hr_app/core/l10n/app_strings.dart';
import 'package:hr_app/features/opportunity/data/repositories/opportunity_repository_impl.dart';
import 'package:hr_app/features/opportunity/domain/entities/opportunity_task.dart';
import 'package:hr_app/features/opportunity/opportunity_providers.dart';
import 'package:hr_app/features/opportunity/presentation/pages/opportunity_contact_create_page.dart';
import 'package:hr_app/features/opportunity/presentation/pages/opportunity_create_page.dart';
import 'package:hr_app/features/opportunity/presentation/pages/opportunity_detail_page.dart';
import 'package:hr_app/features/opportunity/presentation/pages/opportunity_history_page.dart';
import 'package:hr_app/features/opportunity/presentation/pages/opportunity_partner_create_page.dart';
import 'package:hr_app/features/opportunity/presentation/pages/opportunity_task_create_page.dart';
import 'package:hr_app/features/opportunity/presentation/pages/opportunity_task_detail_page.dart';
import 'package:hr_app/features/opportunity/presentation/widgets/opportunity_task_widgets.dart';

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
          GoRoute(
            path: Routes.opportunityDetailSegment,
            builder: (_, state) =>
                OpportunityDetailPage(id: state.pathParameters['id'] ?? ''),
            routes: [
              GoRoute(
                path: Routes.opportunityTaskCreateSegment,
                builder: (_, state) => OpportunityTaskCreatePage(
                  opportunityId: state.pathParameters['id'] ?? '',
                ),
              ),
              GoRoute(
                path: Routes.opportunityTaskDetailSegment,
                builder: (_, state) {
                  final extra = state.extra;
                  return OpportunityTaskDetailPage(
                    opportunityId: state.pathParameters['id'] ?? '',
                    taskId: state.pathParameters['taskId'] ?? '',
                    preview: extra is OpportunityTask ? extra : null,
                  );
                },
              ),
              GoRoute(
                path: Routes.opportunityTaskEditSegment,
                redirect: (_, state) {
                  final extra = state.extra;
                  if (extra is OpportunityTask) return null;
                  return Routes.opportunityDetailPath(
                    state.pathParameters['id'] ?? '',
                  );
                },
                builder: (_, state) => OpportunityTaskCreatePage(
                  opportunityId: state.pathParameters['id'] ?? '',
                  initialTask: state.extra! as OpportunityTask,
                ),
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

/// Opens the history and taps into one opportunity.
Future<void> _openDetail(
  WidgetTester tester,
  InMemoryOpportunityRepository repository, {
  String name = 'Kursi ruang rapat',
}) async {
  tester.view.physicalSize = const Size(414 * 3, 1700 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(_routedApp(repository));
  await tester.pumpAndSettle();
  await tester.tap(find.text(name));
  await tester.pumpAndSettle();
}

Future<void> _pickDueDate(WidgetTester tester) async {
  await tester.tap(find.text(AppStrings.opportunityDatePlaceholder));
  await tester.pumpAndSettle();
  await tester.tap(find.text('20'));
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

/// The action column sits beyond the right edge; scroll the table to it.
Future<void> _revealTaskActions(WidgetTester tester) async {
  await tester.drag(find.byType(SingleChildScrollView), const Offset(-450, 0));
  await tester.pumpAndSettle();
}

void main() {
  group('opportunity detail', () {
    testWidgets('opens from the history card and shows every section', (
      tester,
    ) async {
      await _openDetail(tester, InMemoryOpportunityRepository());

      expect(find.byType(OpportunityDetailPage), findsOneWidget);
      expect(find.text(AppStrings.opportunityDetailTitle), findsOneWidget);
      expect(find.text('PLG-0011'), findsOneWidget);
      expect(find.text('Kursi ruang rapat'), findsOneWidget);
      // The partner appears in the header and in "Pelanggan dan kontak".
      expect(find.text('CV Ruang Kreatif'), findsNWidgets(2));
      expect(find.text('Rp18.500.000'), findsOneWidget);
      expect(find.text('Berjalan'), findsOneWidget);
      // The card date and the first task start on the same day.
      expect(find.text('7 Desember 2026'), findsNWidgets(2));

      expect(find.text(AppStrings.opportunityInfoSection), findsOneWidget);
      expect(find.text('PEN-2026-011'), findsOneWidget);
      expect(find.text('Batavia'), findsOneWidget);
      expect(find.text('IDR'), findsOneWidget);
      expect(find.text('18 Desember 2026'), findsOneWidget);

      expect(find.text(AppStrings.opportunityCustomerSection), findsOneWidget);
      expect(find.text('Nadia Putri'), findsOneWidget);
      expect(find.text('Pelanggan korporat'), findsOneWidget);

      // The section heading and the table column share this label.
      expect(find.text(AppStrings.opportunityOwnerSection), findsNWidgets(2));
      expect(find.text('Raka Pratama'), findsOneWidget);
      expect(find.text('Dina Maharani'), findsOneWidget);

      expect(find.text(AppStrings.opportunityNotesSection), findsOneWidget);
      expect(
        find.text('Konfirmasi jumlah kursi sebelum kirim penawaran.'),
        findsOneWidget,
      );
    });

    testWidgets('lists the linked tasks with the mock columns', (tester) async {
      await _openDetail(tester, InMemoryOpportunityRepository());

      expect(find.text(AppStrings.opportunityTaskSectionTitle), findsOneWidget);
      expect(find.byType(OpportunityTaskTable), findsOneWidget);
      expect(find.text(AppStrings.opportunityTaskAdd), findsOneWidget);

      for (final header in [
        AppStrings.opportunityTaskTableTitle,
        AppStrings.opportunityTaskTableStatus,
        AppStrings.opportunityTaskTableType,
        AppStrings.opportunityTaskTableAssignee,
        AppStrings.opportunityTaskTableStart,
        AppStrings.opportunityTaskTableEnd,
        AppStrings.opportunityTaskTableAction,
      ]) {
        expect(find.text(header), findsWidgets);
      }

      // Two rows share a title, exactly like the mock.
      expect(find.text('Tindak lanjut penawaran kursi'), findsNWidgets(2));
      expect(find.text('Desain halaman pengajuan cuti'), findsOneWidget);
      expect(find.text('Rencana'), findsOneWidget);
      expect(find.text('Proses'), findsOneWidget);
      expect(find.text('Selesai'), findsOneWidget);
      expect(find.text('Telepon'), findsOneWidget);
      expect(find.text('Meeting'), findsOneWidget);
      expect(find.text('Tugas'), findsOneWidget);
      expect(find.text('Syelly Nawlina'), findsNWidgets(3));
      // Shared with the card date above the table.
      expect(find.text('7 Desember 2026'), findsNWidgets(2));
      expect(find.text('9 Desember 2026'), findsOneWidget);
    });

    testWidgets('shows the empty task state on an opportunity without tasks', (
      tester,
    ) async {
      await _openDetail(
        tester,
        InMemoryOpportunityRepository(),
        name: 'Pengadaan meja kantor',
      );

      expect(find.text(AppStrings.opportunityTaskEmpty), findsOneWidget);
      expect(find.byType(OpportunityTaskTable), findsNothing);
    });
  });

  group('opportunity tasks', () {
    testWidgets('adds a task and shows it in the table', (tester) async {
      final repository = InMemoryOpportunityRepository();
      await _openDetail(tester, repository);

      await tester.tap(find.text(AppStrings.opportunityTaskAdd));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.opportunityTaskCreateTitle), findsOneWidget);
      expect(find.text('000029350'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, AppStrings.opportunityTaskTitleHint),
        'Kirim penawaran final',
      );
      await _pickDueDate(tester);
      await tester.enterText(
        find.widgetWithText(
          TextField,
          AppStrings.opportunityTaskDescriptionHint,
        ),
        'Kirim penawaran final ke Nadia.',
      );
      await tester.tap(find.text(AppStrings.opportunityTaskSubmit));
      await tester.pumpAndSettle();

      final tasks = await repository.tasksFor('plg-0011');
      expect(tasks, hasLength(4));
      expect(tasks.first.title, 'Kirim penawaran final');
      expect(find.text(AppStrings.opportunityTaskSaved), findsOneWidget);
      expect(find.text('Kirim penawaran final'), findsOneWidget);
    });

    testWidgets('opens the task detail with the extra fields', (tester) async {
      await _openDetail(tester, InMemoryOpportunityRepository());
      await _revealTaskActions(tester);

      await tester.tap(find.byIcon(Icons.visibility_outlined).first);
      await tester.pumpAndSettle();

      expect(find.byType(OpportunityTaskDetailPage), findsOneWidget);
      // The detail page stays mounted below the pushed task detail, so scope
      // finders to the current page.
      Finder onTaskPage(Finder finder) => find.descendant(
        of: find.byType(OpportunityTaskDetailPage),
        matching: finder,
      );

      expect(
        onTaskPage(find.text(AppStrings.opportunityTaskDetailTitle)),
        findsOneWidget,
      );
      expect(onTaskPage(find.text('000029347')), findsOneWidget);
      expect(onTaskPage(find.text('Batavia')), findsOneWidget);
      expect(onTaskPage(find.text('Telepon')), findsOneWidget);
      // Created and started on the same day, both rendered on the card.
      expect(onTaskPage(find.text('7 Desember 2026')), findsNWidgets(2));
      expect(onTaskPage(find.text('Rencana')), findsOneWidget);
      expect(onTaskPage(find.text('Syelly Nawlina')), findsOneWidget);
      expect(onTaskPage(find.text('Nadia Putri')), findsOneWidget);

      expect(
        onTaskPage(find.text(AppStrings.opportunityTaskDetailAdditional)),
        findsOneWidget,
      );
      expect(
        onTaskPage(find.text('PLG-0011 · Kursi ruang rapat')),
        findsOneWidget,
      );
      expect(onTaskPage(find.text('10:00 WIB')), findsOneWidget);
      expect(onTaskPage(find.text('9 Desember 2026')), findsOneWidget);
      expect(onTaskPage(find.text('15 menit')), findsOneWidget);
      expect(onTaskPage(find.text('30 menit')), findsOneWidget);
      expect(
        onTaskPage(
          find.text(
            'Hubungi Nadia untuk menanyakan tanggapan atas penawaran dan '
            'mencatat langkah berikutnya.',
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('edits a task from the table', (tester) async {
      final repository = InMemoryOpportunityRepository();
      await _openDetail(tester, repository);
      await _revealTaskActions(tester);

      await tester.tap(find.byIcon(Icons.edit_outlined).first);
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.opportunityTaskEditTitle), findsOneWidget);
      final title = find.byType(TextField).at(1);
      expect(
        tester.widget<TextField>(title).controller?.text,
        'Tindak lanjut penawaran kursi',
      );

      await tester.enterText(title, 'Tindak lanjut penawaran meja');
      await tester.tap(find.text(AppStrings.opportunityTaskSaveChanges));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.opportunityTaskUpdated), findsOneWidget);
      expect(find.text('Tindak lanjut penawaran meja'), findsOneWidget);
      final tasks = await repository.tasksFor('plg-0011');
      expect(tasks.first.title, 'Tindak lanjut penawaran meja');
      // The other row with the old title is untouched.
      expect(find.text('Tindak lanjut penawaran kursi'), findsOneWidget);
    });

    testWidgets('marks a task complete', (tester) async {
      final repository = InMemoryOpportunityRepository();
      await _openDetail(tester, repository);
      await _revealTaskActions(tester);

      await tester.tap(find.byIcon(Icons.check_rounded).first);
      await tester.pumpAndSettle();

      expect(
        find.text(AppStrings.opportunityTaskCompleteConfirmTitle),
        findsOneWidget,
      );
      await tester.tap(find.text(AppStrings.opportunityTaskComplete));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.opportunityTaskCompleted), findsOneWidget);
      final tasks = await repository.tasksFor('plg-0011');
      expect(tasks.first.status, OpportunityTaskStatus.completed);
      // Two completed rows now, and the finished row lost its edit actions.
      expect(find.text('Selesai'), findsNWidgets(2));
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    });

    testWidgets('deletes a task after confirmation', (tester) async {
      final repository = InMemoryOpportunityRepository();
      await _openDetail(tester, repository);
      await _revealTaskActions(tester);

      await tester.tap(find.byIcon(Icons.delete_outline_rounded).first);
      await tester.pumpAndSettle();

      expect(
        find.text(AppStrings.opportunityTaskDeleteConfirmTitle),
        findsOneWidget,
      );
      await tester.tap(find.text(AppStrings.opportunityTaskDelete).last);
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.opportunityTaskDeleted), findsOneWidget);
      expect(await repository.tasksFor('plg-0011'), hasLength(2));
      expect(find.byType(OpportunityTaskTable), findsOneWidget);
    });
  });
}
