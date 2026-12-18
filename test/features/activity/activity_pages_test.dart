import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hr_app/app/router/routes.dart';
import 'package:hr_app/app/theme/app_palette.dart';
import 'package:hr_app/app/theme/app_theme.dart';
import 'package:hr_app/core/l10n/app_strings.dart';
import 'package:hr_app/features/activity/activity_providers.dart';
import 'package:hr_app/features/activity/domain/entities/activity.dart';
import 'package:hr_app/features/activity/domain/entities/activity_employee.dart';
import 'package:hr_app/features/activity/domain/entities/activity_task.dart';
import 'package:hr_app/features/activity/presentation/pages/activity_create_page.dart';
import 'package:hr_app/features/activity/presentation/pages/activity_detail_page.dart';
import 'package:hr_app/features/activity/presentation/pages/activity_page.dart';
import 'package:hr_app/features/activity/presentation/pages/activity_task_create_page.dart';
import 'package:hr_app/features/activity/presentation/pages/activity_task_detail_page.dart';
import 'package:hr_app/features/auth/domain/entities/auth_session.dart';
import 'package:hr_app/features/auth/presentation/state/auth_controller.dart';

import 'fake_activity_repository.dart';

const _me = AuthSession(
  userId: '1',
  username: 'jovi@edifly-si.com',
  displayName: 'Jovi',
);

Widget _app(Widget child, FakeActivityRepository repository) {
  return ProviderScope(
    overrides: [
      activityRepositoryProvider.overrideWithValue(repository),
      currentSessionProvider.overrideWithValue(_me),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      debugShowCheckedModeBanner: false,
      home: child,
    ),
  );
}

Activity _activity({
  List<ActivityEmployee> assignees = const [],
  List<ActivityTask> tasks = const [],
  bool isCreator = false,
  String documentNumber = '',
}) {
  final now = DateTime.now();
  return Activity(
    id: 'a1',
    title: 'Audit stok gudang',
    description: 'Periksa stok fisik dan cocokkan dengan sistem.',
    status: ActivityStatus.inProgress,
    priority: ActivityPriority.high,
    startDate: DateTime(now.year, now.month, 10),
    targetDueDate: DateTime(now.year, now.month, 20),
    picName: 'Jovi',
    assignees: assignees,
    tasks: tasks,
    totalTasks: 4,
    completedTasks: 1,
    documentNumber: documentNumber,
    isCreator: isCreator,
  );
}

Future<void> _scrollPageTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

ActivityTask _task({
  String id = 'TASK-2026-0001',
  String title = 'Membuat halaman UI Absensi',
  ActivityTaskStatus status = ActivityTaskStatus.completed,
  String description = 'Integrasi endpoint clock in/out',
  String adUserId = 'emp-1',
  String creatorName = 'Jovi',
  String attachments = '',
  DateTime? created,
  DateTime? plannedDueDate,
  DateTime? actualCompletedDate,
}) {
  return ActivityTask(
    id: id,
    title: title,
    status: status,
    description: description,
    adUserId: adUserId,
    creatorName: creatorName,
    attachments: attachments,
    created: created ?? DateTime(2026, 11, 25),
    plannedDueDate: plannedDueDate ?? DateTime(2026, 11, 28),
    actualCompletedDate: actualCompletedDate,
  );
}

void main() {
  testWidgets('activity list renders the card details', (tester) async {
    final activity = _activity();
    final repository = FakeActivityRepository(activitiesValue: [activity]);

    await tester.pumpWidget(_app(const ActivityPage(), repository));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.activityPageTitle), findsOneWidget);
    expect(find.text('a1'), findsOneWidget);
    expect(find.text('Audit stok gudang'), findsOneWidget);
    expect(
      find.text(AppStrings.activityCreatedAt(activity.startDate)),
      findsOneWidget,
    );
    // The list card carries the colored priority pill, but no status or
    // progress.
    final priority = tester.widget<Text>(find.text('Tinggi'));
    expect(priority.style?.color, AppPalette.priorityHigh);
    expect(find.text('Berjalan'), findsNothing);
    expect(find.text('25%'), findsNothing);
    expect(find.text(AppStrings.activityEmpty), findsNothing);
  });

  testWidgets('activity list shows the empty state', (tester) async {
    final repository = FakeActivityRepository();

    await tester.pumpWidget(_app(const ActivityPage(), repository));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.activityEmpty), findsOneWidget);
  });

  testWidgets('returns to the current month after a successful create', (
    tester,
  ) async {
    final now = DateTime.now();
    final current = DateTime(now.year, now.month);
    final previous = DateTime(now.year, now.month - 1);
    final rows = <Activity>[_activity()];
    final repository = FakeActivityRepository(activitiesValue: rows);
    final router = GoRouter(
      initialLocation: Routes.activity,
      routes: [
        GoRoute(
          path: Routes.activity,
          builder: (_, _) => const ActivityPage(),
          routes: [
            GoRoute(
              path: Routes.activityCreateSegment,
              builder: (context, _) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => context.pop((
                      activity: rows.last,
                      message: AppStrings.activityCreateSuccess,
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
          activityRepositoryProvider.overrideWithValue(repository),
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

    final container = ProviderScope.containerOf(
      tester.element(find.byType(ActivityPage)),
      listen: false,
    );
    container.read(activityFilterProvider.notifier).setMonth(previous);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.activityEmpty), findsOneWidget);

    // Stands in for the row the API returns after a successful create.
    rows.add(
      Activity(
        id: 'a2',
        title: 'Aktivitas baru',
        description: 'Dibuat setelah filter bulan sebelumnya.',
        status: ActivityStatus.inProgress,
        priority: ActivityPriority.medium,
        startDate: DateTime(now.year, now.month, 12),
        targetDueDate: DateTime(now.year, now.month, 20),
      ),
    );

    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('finish-create'));
    await tester.pumpAndSettle();

    // The filter snaps back to the current month so the new row is visible.
    expect(container.read(activityFilterProvider).month, current);
    expect(find.text('Aktivitas baru'), findsOneWidget);
    expect(find.text(AppStrings.formatMonthYearLong(current)), findsWidgets);
    expect(find.text(AppStrings.formatMonthYearLong(previous)), findsNothing);
  });

  testWidgets('activity list and detail show the API value as the id', (
    tester,
  ) async {
    final activity = _activity(documentNumber: 'ACT-2026-0001');
    final repository = FakeActivityRepository(
      activitiesValue: [activity],
      detailValue: activity,
      tasksValue: const [],
    );

    await tester.pumpWidget(_app(const ActivityPage(), repository));
    await tester.pumpAndSettle();

    expect(find.text('ACT-2026-0001'), findsOneWidget);
    expect(find.text('a1'), findsNothing);

    await tester.pumpWidget(
      _app(const ActivityDetailPage(id: 'a1'), repository),
    );
    await tester.pumpAndSettle();

    expect(find.text('ACT-2026-0001'), findsOneWidget);
    expect(find.text('a1'), findsNothing);
  });

  testWidgets('activity create submits the form with an assignee', (
    tester,
  ) async {
    final repository = FakeActivityRepository(
      employeesValue: const [
        ActivityEmployee(
          id: 'emp-1',
          employeeNumber: 'EMP-001',
          fullName: 'Budi Santoso',
        ),
      ],
    );

    await tester.pumpWidget(_app(const ActivityCreatePage(), repository));
    await tester.pumpAndSettle();

    // Opening the form must not fetch the assignee directory.
    expect(repository.employeeLoads, 0);
    expect(find.text(AppStrings.activityIdAuto), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Audit stok gudang');

    // The target field is the only one still showing the date placeholder.
    await tester.tap(find.text(AppStrings.leaveDatePlaceholder));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).last, 'Budi');
    // Let the 500 ms debounce fire before the options are expected.
    await tester.pump(const Duration(milliseconds: 550));
    await tester.pumpAndSettle();

    expect(repository.employeeLoads, 1);
    expect(repository.lastAssigneeQuery, 'Budi');

    // The form is taller than the test viewport, so scroll the lazy list until
    // the assignee option is on screen before tapping it.
    await tester.scrollUntilVisible(
      find.text('Budi Santoso'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Budi Santoso'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text(AppStrings.activitySubmit),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.activitySubmit));
    await tester.pumpAndSettle();

    expect(repository.lastCreateTitle, 'Audit stok gudang');
    expect(repository.lastCreatePriority, ActivityPriority.medium);
    expect(repository.lastCreateAssignees, ['emp-1']);
    expect(repository.lastCreateTarget, isNotNull);
  });

  testWidgets('assignee search debounces keystrokes into one request', (
    tester,
  ) async {
    final repository = FakeActivityRepository(
      employeesValue: const [
        ActivityEmployee(
          id: 'emp-1',
          employeeNumber: 'EMP-001',
          fullName: 'Budi Santoso',
        ),
      ],
    );

    await tester.pumpWidget(_app(const ActivityCreatePage(), repository));
    await tester.pumpAndSettle();

    final field = find.byType(TextField).last;
    await tester.enterText(field, 'B');
    await tester.pump(const Duration(milliseconds: 200));
    await tester.enterText(field, 'Bu');
    await tester.pump(const Duration(milliseconds: 200));
    await tester.enterText(field, 'Budi');
    await tester.pump(const Duration(milliseconds: 200));

    // Still inside the debounce window, so nothing has been fetched.
    expect(repository.employeeLoads, 0);

    await tester.pump(const Duration(milliseconds: 550));
    await tester.pumpAndSettle();

    expect(repository.employeeLoads, 1);
    expect(repository.lastAssigneeQuery, 'Budi');
  });

  testWidgets('activity create requires a title', (tester) async {
    final repository = FakeActivityRepository();

    await tester.pumpWidget(_app(const ActivityCreatePage(), repository));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text(AppStrings.activitySubmit),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.activitySubmit));
    await tester.pumpAndSettle();

    expect(repository.lastCreateTitle, isNull);
    expect(find.text(AppStrings.activityRequiredField), findsOneWidget);
  });

  testWidgets('activity detail shows the info, assignees and task table', (
    tester,
  ) async {
    final task = _task(actualCompletedDate: DateTime(2026, 11, 26));
    final repository = FakeActivityRepository(
      detailValue: _activity(
        assignees: const [
          ActivityEmployee(
            id: 'emp-1',
            employeeNumber: 'EMP-001',
            fullName: 'Budi Santoso',
          ),
        ],
        tasks: [task],
      ),
      tasksValue: [task],
    );

    await tester.pumpWidget(
      _app(const ActivityDetailPage(id: 'a1'), repository),
    );
    await tester.pumpAndSettle();

    expect(repository.lastDetailId, 'a1');
    expect(repository.lastTasksId, 'a1');
    expect(find.text('a1'), findsOneWidget);
    expect(find.text('Audit stok gudang'), findsOneWidget);
    expect(find.text(AppStrings.activityInfoSection), findsOneWidget);
    final priority = tester.widget<Text>(find.text('Tinggi'));
    expect(priority.style?.color, AppPalette.priorityHigh);
    expect(find.text('Jovi'), findsOneWidget);
    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(
      find.text('Periksa stok fisik dan cocokkan dengan sistem.'),
      findsOneWidget,
    );
    // The task history sits outside the card, in a horizontal table.
    expect(find.text(AppStrings.activityTaskHistoryTitle), findsOneWidget);
    expect(find.text(AppStrings.activityTaskTableId), findsOneWidget);
    expect(find.text(AppStrings.activityTaskTableStatus), findsOneWidget);
    expect(find.text('TASK-2026-0001'), findsOneWidget);
    expect(find.text('Membuat halaman UI Absensi'), findsOneWidget);
    expect(find.text('Selesai'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('activity creator can remove an assignee', (tester) async {
    final repository = FakeActivityRepository(
      detailValue: _activity(
        isCreator: true,
        assignees: const [
          ActivityEmployee(
            id: 'emp-1',
            employeeNumber: 'EMP-001',
            fullName: 'Budi Santoso',
          ),
        ],
      ),
      tasksValue: const [],
    );

    await tester.pumpWidget(
      _app(const ActivityDetailPage(id: 'a1'), repository),
    );
    await tester.pumpAndSettle();

    final removeButton = find.byTooltip(AppStrings.activityRemoveAssignee);
    await _scrollPageTo(tester, removeButton);
    await tester.tap(removeButton);
    await tester.pumpAndSettle();

    expect(
      find.text(AppStrings.activityRemoveAssigneeConfirmTitle),
      findsOneWidget,
    );
    await tester.tap(find.text(AppStrings.activityRemoveAssigneeAction));
    await tester.pumpAndSettle();

    expect(repository.lastUnassignedActivityId, 'a1');
    expect(repository.lastUnassignedUserId, 'emp-1');
    expect(find.text(AppStrings.activityRemoveAssigneeSuccess), findsOneWidget);
  });

  testWidgets('non-creator cannot remove an assignee', (tester) async {
    final repository = FakeActivityRepository(
      detailValue: _activity(
        assignees: const [
          ActivityEmployee(
            id: 'emp-1',
            employeeNumber: 'EMP-001',
            fullName: 'Budi Santoso',
          ),
        ],
      ),
      tasksValue: const [],
    );

    await tester.pumpWidget(
      _app(const ActivityDetailPage(id: 'a1'), repository),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip(AppStrings.activityRemoveAssignee), findsNothing);
  });

  testWidgets('activity detail shows the empty task state', (tester) async {
    final repository = FakeActivityRepository(
      detailValue: _activity(),
      tasksValue: const [],
    );

    await tester.pumpWidget(
      _app(const ActivityDetailPage(id: 'a1'), repository),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.text(AppStrings.activityTaskEmpty), findsOneWidget);
  });

  testWidgets('task table completes a task from the action column', (
    tester,
  ) async {
    final task = _task(status: ActivityTaskStatus.inProgress);
    final repository = FakeActivityRepository(
      detailValue: _activity(tasks: [task]),
      tasksValue: [task],
    );

    await tester.pumpWidget(
      _app(const ActivityDetailPage(id: 'a1'), repository),
    );
    await tester.pumpAndSettle();

    final complete = find.byTooltip(AppStrings.activityTaskCompleteAction);
    await _scrollPageTo(tester, complete);
    await tester.tap(complete);
    await tester.pumpAndSettle();

    final dialog = find.byType(AlertDialog);
    expect(dialog, findsOneWidget);
    await tester.tap(
      find.descendant(
        of: dialog,
        matching: find.text(AppStrings.activityTaskCompleteAction),
      ),
    );
    await tester.pumpAndSettle();

    expect(repository.lastCompletedTaskId, 'TASK-2026-0001');
  });

  testWidgets('task table cancels a task with a reason', (tester) async {
    final task = _task(status: ActivityTaskStatus.inProgress);
    final repository = FakeActivityRepository(
      detailValue: _activity(tasks: [task]),
      tasksValue: [task],
    );

    await tester.pumpWidget(
      _app(const ActivityDetailPage(id: 'a1'), repository),
    );
    await tester.pumpAndSettle();

    final cancel = find.byTooltip(AppStrings.activityTaskCancelAction);
    await _scrollPageTo(tester, cancel);
    await tester.tap(cancel);
    await tester.pumpAndSettle();

    final dialog = find.byType(AlertDialog);
    expect(dialog, findsOneWidget);
    await tester.enterText(
      find.descendant(of: dialog, matching: find.byType(TextField)),
      'Prioritas berubah',
    );
    await tester.tap(
      find.descendant(
        of: dialog,
        matching: find.text(AppStrings.activityTaskCancelAction),
      ),
    );
    await tester.pumpAndSettle();

    expect(repository.lastCancelledTaskId, 'TASK-2026-0001');
    expect(repository.lastCancellationReason, 'Prioritas berubah');
  });

  testWidgets('task table is horizontally scrollable', (tester) async {
    final task = _task();
    final repository = FakeActivityRepository(
      detailValue: _activity(tasks: [task]),
      tasksValue: [task],
    );

    await tester.pumpWidget(
      _app(const ActivityDetailPage(id: 'a1'), repository),
    );
    await tester.pumpAndSettle();

    final horizontal = find.byWidgetPredicate(
      (widget) =>
          widget is SingleChildScrollView &&
          widget.scrollDirection == Axis.horizontal,
    );
    expect(horizontal, findsOneWidget);

    final tableColumn = find
        .descendant(of: horizontal, matching: find.byType(Column))
        .first;
    expect(tester.getSize(tableColumn).width, greaterThan(300));
  });

  testWidgets('task detail page shows the info, attachment and actions', (
    tester,
  ) async {
    final task = _task(
      status: ActivityTaskStatus.inProgress,
      attachments: 'dokumen-pendukung.pdf',
    );
    final repository = FakeActivityRepository(
      detailValue: _activity(tasks: [task]),
      tasksValue: [task],
    );

    await tester.pumpWidget(
      _app(
        ActivityTaskDetailPage(activityId: 'a1', taskId: task.id),
        repository,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.activityTaskDetailTitle), findsOneWidget);
    expect(find.text(AppStrings.activityTaskCardTitle), findsOneWidget);
    expect(find.text('TASK-2026-0001'), findsOneWidget);
    expect(find.text('Proses'), findsOneWidget);
    expect(find.text('Integrasi endpoint clock in/out'), findsOneWidget);
    expect(find.text('dokumen-pendukung.pdf'), findsOneWidget);
    expect(find.text(AppStrings.activityTaskCompleteAction), findsOneWidget);
    expect(find.text(AppStrings.activityTaskCancelAction), findsOneWidget);
  });

  testWidgets('task detail page completes a task', (tester) async {
    final task = _task(status: ActivityTaskStatus.inProgress);
    final repository = FakeActivityRepository(
      detailValue: _activity(tasks: [task]),
      tasksValue: [task],
    );

    await tester.pumpWidget(
      _app(
        ActivityTaskDetailPage(activityId: 'a1', taskId: task.id),
        repository,
      ),
    );
    await tester.pumpAndSettle();

    final completeButton = find.text(AppStrings.activityTaskCompleteAction);
    await tester.scrollUntilVisible(
      completeButton,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(completeButton);
    await tester.pumpAndSettle();

    final dialog = find.byType(AlertDialog);
    expect(dialog, findsOneWidget);
    await tester.tap(
      find.descendant(
        of: dialog,
        matching: find.text(AppStrings.activityTaskCompleteAction),
      ),
    );
    await tester.pumpAndSettle();

    expect(repository.lastCompletedTaskId, 'TASK-2026-0001');
  });

  testWidgets('task create page submits the form', (tester) async {
    final repository = FakeActivityRepository();

    await tester.pumpWidget(
      _app(const ActivityTaskCreatePage(activityId: 'a1'), repository),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.activityTaskIdAuto), findsOneWidget);
    expect(find.text(AppStrings.activityTaskStartLabel), findsOneWidget);
    expect(find.text(AppStrings.activityTaskEndLabel), findsOneWidget);

    await tester.enterText(
      find.byType(TextField).at(0),
      'Membuat halaman task',
    );
    await tester.enterText(
      find.byType(TextField).at(1),
      'Desain form task baru',
    );

    await tester.tap(find.text(AppStrings.leaveDatePlaceholder));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text(AppStrings.activityTaskSubmit),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.activityTaskSubmit));
    await tester.pumpAndSettle();

    expect(repository.lastCreateTaskActivityId, 'a1');
    expect(repository.lastCreateTaskTitle, 'Membuat halaman task');
    expect(repository.lastCreateTaskDescription, 'Desain form task baru');
    expect(repository.lastCreateTaskDue, isNotNull);
  });

  testWidgets('task create page requires a title and description', (
    tester,
  ) async {
    final repository = FakeActivityRepository();

    await tester.pumpWidget(
      _app(const ActivityTaskCreatePage(activityId: 'a1'), repository),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text(AppStrings.activityTaskSubmit),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.activityTaskSubmit));
    await tester.pumpAndSettle();

    expect(repository.lastCreateTaskTitle, isNull);
    expect(find.text(AppStrings.activityRequiredField), findsOneWidget);
  });
}
