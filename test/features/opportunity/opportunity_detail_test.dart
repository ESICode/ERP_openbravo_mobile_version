import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hr_app/app/router/routes.dart';
import 'package:hr_app/app/theme/app_theme.dart';
import 'package:hr_app/core/l10n/app_strings.dart';
import 'package:hr_app/features/opportunity/data/repositories/opportunity_repository_impl.dart';
import 'package:hr_app/features/opportunity/domain/entities/opportunity.dart';
import 'package:hr_app/features/opportunity/domain/entities/opportunity_task.dart';
import 'package:hr_app/features/opportunity/opportunity_providers.dart';
import 'package:hr_app/features/opportunity/presentation/pages/opportunity_contact_create_page.dart';
import 'package:hr_app/features/opportunity/presentation/pages/opportunity_create_page.dart';
import 'package:hr_app/features/opportunity/presentation/pages/opportunity_detail_page.dart';
import 'package:hr_app/features/opportunity/presentation/pages/opportunity_history_page.dart';
import 'package:hr_app/features/opportunity/presentation/pages/opportunity_partner_create_page.dart';
import 'package:hr_app/features/opportunity/presentation/pages/opportunity_task_create_page.dart';
import 'package:hr_app/features/opportunity/presentation/pages/opportunity_task_detail_page.dart';
import 'package:hr_app/features/opportunity/presentation/widgets/opportunity_form_fields.dart';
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
                path: Routes.opportunityEditSegment,
                redirect: (_, state) {
                  final extra = state.extra;
                  if (extra is Opportunity) return null;
                  return Routes.opportunityDetailPath(
                    state.pathParameters['id'] ?? '',
                  );
                },
                builder: (_, state) => OpportunityCreatePage(
                  initialOpportunity: state.extra! as Opportunity,
                ),
              ),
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
  double height = 1700,
}) async {
  tester.view.physicalSize = Size(414 * 3, height * 3);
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
  await tester.drag(
    find.descendant(
      of: find.byType(OpportunityTaskTable),
      matching: find.byType(SingleChildScrollView),
    ),
    const Offset(-450, 0),
  );
  await tester.pumpAndSettle();
}

/// Finds an action icon inside the task table, not the opportunity card.
Finder _taskActionIcon(IconData icon) => find.descendant(
  of: find.byType(OpportunityTaskTable),
  matching: find.byIcon(icon),
);

/// Finds the editable field under the [OpportunityTextField] with [label].
Finder _fieldInput(String label) => find.descendant(
  of: find.byWidgetPredicate(
    (widget) => widget is OpportunityTextField && widget.label == label,
  ),
  matching: find.byType(TextField),
);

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
      expect(find.text('Rp18,500,000'), findsOneWidget);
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

      // The newly added task also prefills the edit form.
      await _revealTaskActions(tester);
      await tester.tap(_taskActionIcon(Icons.edit_outlined).first);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(
              _fieldInput(AppStrings.opportunityTaskTitleLabel),
            )
            .controller
            ?.text,
        'Kirim penawaran final',
      );
      expect(
        tester
            .widget<TextField>(
              _fieldInput(AppStrings.opportunityTaskDescriptionLabel),
            )
            .controller
            ?.text,
        'Kirim penawaran final ke Nadia.',
      );
      expect(
        tester
            .widget<TextField>(
              _fieldInput(AppStrings.opportunityTaskDocumentLabel),
            )
            .controller
            ?.text,
        '000029350',
      );
    });

    testWidgets('opens the task detail with the extra fields', (tester) async {
      await _openDetail(tester, InMemoryOpportunityRepository());
      await _revealTaskActions(tester);

      await tester.tap(_taskActionIcon(Icons.visibility_outlined).first);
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

      await tester.tap(_taskActionIcon(Icons.edit_outlined).first);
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

    testWidgets('prefills every task field when editing', (tester) async {
      final repository = InMemoryOpportunityRepository();
      await _openDetail(tester, repository, height: 2200);
      await _revealTaskActions(tester);

      await tester.tap(_taskActionIcon(Icons.edit_outlined).first);
      await tester.pumpAndSettle();

      final page = find.byType(OpportunityTaskCreatePage);
      expect(page, findsOneWidget);
      expect(find.text(AppStrings.opportunityTaskEditTitle), findsOneWidget);

      final textFields = {
        for (final field in tester.widgetList<OpportunityTextField>(
          find.descendant(
            of: page,
            matching: find.byType(OpportunityTextField),
          ),
        ))
          field.label: field.controller?.text,
      };
      expect(textFields[AppStrings.opportunityTaskDocumentLabel], '000029347');
      expect(
        textFields[AppStrings.opportunityTaskTitleLabel],
        'Tindak lanjut penawaran kursi',
      );
      expect(textFields[AppStrings.opportunityTaskReminderLabel], '15 menit');
      expect(textFields[AppStrings.opportunityTaskDurationLabel], '30 menit');
      expect(
        textFields[AppStrings.opportunityTaskDescriptionLabel],
        'Hubungi Nadia untuk menanyakan tanggapan atas penawaran dan '
        'mencatat langkah berikutnya.',
      );

      final selectFields = {
        for (final field in tester.widgetList<OpportunitySelectField>(
          find.descendant(
            of: page,
            matching: find.byType(OpportunitySelectField),
          ),
        ))
          field.label: field.value,
      };
      expect(
        selectFields[AppStrings.opportunityTaskOrganizationLabel],
        'Batavia',
      );
      expect(
        selectFields[AppStrings.opportunityTaskStatusLabel],
        AppStrings.opportunityTaskStatusPlanned,
      );
      expect(
        selectFields[AppStrings.opportunityTaskUserLabel],
        'Syelly Nawlina',
      );
      expect(selectFields[AppStrings.opportunityTaskPicLabel], 'Nadia Putri');
      expect(
        selectFields[AppStrings.opportunityTaskOpportunityLabel],
        'PLG-0011 · Kursi ruang rapat',
      );

      final dateFields = {
        for (final field in tester.widgetList<OpportunityDateField>(
          find.descendant(
            of: page,
            matching: find.byType(OpportunityDateField),
          ),
        ))
          field.label: field.value,
      };
      expect(dateFields[AppStrings.opportunityTaskStartLabel], '07/12/2026');
      expect(dateFields[AppStrings.opportunityTaskTimeLabel], '10:00 WIB');
      expect(dateFields[AppStrings.opportunityTaskTargetLabel], '09/12/2026');

      expect(
        tester
            .widget<OpportunityTaskTypeSelector>(
              find.byType(OpportunityTaskTypeSelector),
            )
            .value,
        OpportunityTaskType.phone,
      );

      // Change fields and save, then reopen to confirm the updated data is
      // shown again instead of defaults.
      await tester.tap(
        find.descendant(
          of: page,
          matching: find.text(AppStrings.opportunityTaskTypeTask),
        ),
      );
      await tester.enterText(
        _fieldInput(AppStrings.opportunityTaskTitleLabel),
        'Kirim penawaran meja',
      );
      await tester.enterText(
        _fieldInput(AppStrings.opportunityTaskReminderLabel),
        '1 jam',
      );
      await tester.enterText(
        _fieldInput(AppStrings.opportunityTaskDurationLabel),
        '60 menit',
      );
      await tester.enterText(
        _fieldInput(AppStrings.opportunityTaskDescriptionLabel),
        'Kirim penawaran terbaru ke Nadia.',
      );
      await tester.tap(find.text(AppStrings.opportunityTaskSaveChanges));
      await tester.pumpAndSettle();

      final updated = (await repository.tasksFor('plg-0011'))
          .firstWhere((task) => task.id == 'tsk-0001');
      expect(updated.title, 'Kirim penawaran meja');
      expect(updated.type, OpportunityTaskType.task);
      expect(updated.reminder, '1 jam');
      expect(updated.duration, '60 menit');
      expect(updated.description, 'Kirim penawaran terbaru ke Nadia.');
      expect(updated.startDate, DateTime(2026, 12, 7));
      expect(updated.dueDate, DateTime(2026, 12, 9));
      expect(updated.startTime, '10:00');
      expect(updated.assignee, 'Syelly Nawlina');
      expect(updated.pic, 'Nadia Putri');
      expect(updated.organization, 'Batavia');

      await _revealTaskActions(tester);
      await tester.tap(_taskActionIcon(Icons.edit_outlined).first);
      await tester.pumpAndSettle();

      final reopenedText = {
        for (final field in tester.widgetList<OpportunityTextField>(
          find.byType(OpportunityTextField),
        ))
          field.label: field.controller?.text,
      };
      expect(
        reopenedText[AppStrings.opportunityTaskTitleLabel],
        'Kirim penawaran meja',
      );
      expect(reopenedText[AppStrings.opportunityTaskReminderLabel], '1 jam');
      expect(
        reopenedText[AppStrings.opportunityTaskDescriptionLabel],
        'Kirim penawaran terbaru ke Nadia.',
      );
      expect(
        tester
            .widget<OpportunityTaskTypeSelector>(
              find.byType(OpportunityTaskTypeSelector),
            )
            .value,
        OpportunityTaskType.task,
      );
    });

    testWidgets('marks a task complete', (tester) async {
      final repository = InMemoryOpportunityRepository();
      await _openDetail(tester, repository);
      await _revealTaskActions(tester);

      await tester.tap(_taskActionIcon(Icons.check_rounded).first);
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

      await tester.tap(_taskActionIcon(Icons.delete_outline_rounded).first);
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

  group('opportunity edit and delete', () {
    testWidgets('prefills the edit form and saves the changes', (tester) async {
      final repository = InMemoryOpportunityRepository();
      await _openDetail(tester, repository, height: 2400);

      await tester.tap(find.byTooltip(AppStrings.opportunityEdit));
      await tester.pumpAndSettle();

      final page = find.byType(OpportunityCreatePage);
      expect(page, findsOneWidget);
      expect(find.text(AppStrings.opportunityEditTitle), findsOneWidget);

      final textFields = {
        for (final field in tester.widgetList<OpportunityTextField>(
          find.descendant(
            of: page,
            matching: find.byType(OpportunityTextField),
          ),
        ))
          field.label: field.controller?.text,
      };
      expect(textFields[AppStrings.opportunityNameLabel], 'Kursi ruang rapat');
      expect(textFields[AppStrings.opportunityDocumentLabel], 'PEN-2026-011');
      expect(textFields[AppStrings.opportunityEstimatedRevenue], '18,500,000');
      expect(
        textFields[AppStrings.opportunityNotesLabel],
        'Konfirmasi jumlah kursi sebelum kirim penawaran.',
      );

      final selectFields = {
        for (final field in tester.widgetList<OpportunitySelectField>(
          find.descendant(
            of: page,
            matching: find.byType(OpportunitySelectField),
          ),
        ))
          field.label: field.value,
      };
      expect(selectFields[AppStrings.opportunityOrganizationLabel], 'Batavia');
      expect(selectFields[AppStrings.opportunityCurrencyLabel], 'IDR');
      final searchFields = {
        for (final field in tester.widgetList<OpportunitySearchField>(
          find.descendant(
            of: page,
            matching: find.byType(OpportunitySearchField),
          ),
        ))
          field.label: field.value,
      };
      expect(
        searchFields[AppStrings.opportunityPartnerLabel],
        'CV Ruang Kreatif',
      );
      expect(searchFields[AppStrings.opportunityContactLabel], 'Nadia Putri');
      expect(
        selectFields[AppStrings.opportunityPartnerCategoryLabel],
        'Pelanggan korporat',
      );
      expect(selectFields[AppStrings.opportunityOwnerLabel], 'Raka Pratama');
      expect(selectFields[AppStrings.opportunityCoOwnerLabel], 'Dina Maharani');
      expect(
        selectFields[AppStrings.opportunityStatusLabel],
        AppStrings.opportunityStatusInProgress,
      );

      final dateFields = {
        for (final field in tester.widgetList<OpportunityDateField>(
          find.descendant(
            of: page,
            matching: find.byType(OpportunityDateField),
          ),
        ))
          field.label: field.value,
      };
      expect(dateFields[AppStrings.opportunityTargetDateLabel], '18/12/2026');

      await tester.enterText(
        _fieldInput(AppStrings.opportunityNameLabel),
        'Kursi ruang rapat baru',
      );
      await tester.enterText(
        _fieldInput(AppStrings.opportunityEstimatedRevenue),
        '20000000',
      );
      expect(
        tester
            .widget<TextField>(
              _fieldInput(AppStrings.opportunityEstimatedRevenue),
            )
            .controller
            ?.text,
        '20,000,000',
      );
      await tester.tap(find.text(AppStrings.opportunitySave));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.opportunityUpdated), findsOneWidget);
      final updated = await repository.detail('plg-0011');
      expect(updated, isNotNull);
      expect(updated!.name, 'Kursi ruang rapat baru');
      expect(updated.estimatedRevenue, 20000000);
      expect(updated.status, OpportunityStatus.inProgress);
      expect(updated.documentNumber, 'PEN-2026-011');
      expect(updated.partnerName, 'CV Ruang Kreatif');

      expect(find.byType(OpportunityDetailPage), findsOneWidget);
      expect(find.text('Kursi ruang rapat baru'), findsOneWidget);
      expect(find.text('Rp20,000,000'), findsOneWidget);
    });

    testWidgets('deletes the opportunity and its tasks after confirmation', (
      tester,
    ) async {
      final repository = InMemoryOpportunityRepository();
      await _openDetail(tester, repository);

      await tester.tap(find.byTooltip(AppStrings.opportunityDelete));
      await tester.pumpAndSettle();

      expect(
        find.text(AppStrings.opportunityDeleteConfirmTitle),
        findsOneWidget,
      );
      await tester.tap(find.text(AppStrings.opportunityDeleteAction));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.opportunityDeleted), findsOneWidget);
      expect(find.byType(OpportunityHistoryPage), findsOneWidget);
      expect(await repository.detail('plg-0011'), isNull);
      expect(await repository.tasksFor('plg-0011'), isEmpty);
      expect(await repository.history(), hasLength(5));
      expect(find.text('Kursi ruang rapat'), findsNothing);
    });
  });
}
