import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/app/theme/app_theme.dart';
import 'package:hr_app/features/activity/activity_providers.dart';
import 'package:hr_app/features/activity/domain/entities/activity.dart';
import 'package:hr_app/features/activity/presentation/pages/activity_page.dart';
import 'package:hr_app/features/auth/domain/entities/auth_session.dart';
import 'package:hr_app/features/auth/presentation/state/auth_controller.dart';

import 'fake_activity_repository.dart';

const _me = AuthSession(
  userId: '1',
  username: 'jovi@edifly-si.com',
  displayName: 'Jovi',
);

Activity _activity(String title, DateTime start) {
  return Activity(
    id: title,
    title: title,
    description: '',
    status: ActivityStatus.inProgress,
    priority: ActivityPriority.medium,
    startDate: start,
    targetDueDate: start,
  );
}

ProviderContainer _container(FakeActivityRepository repository) {
  return ProviderContainer(
    overrides: [
      activityRepositoryProvider.overrideWithValue(repository),
      currentSessionProvider.overrideWithValue(_me),
    ],
  );
}

/// Lets the provider rebuild after a filter change before awaiting the rows.
Future<List<Activity>> _rows(ProviderContainer container) async {
  await Future<void>.delayed(Duration.zero);
  return container.read(activityListProvider.future);
}

void main() {
  test('filters rows by the month held in the filter provider', () async {
    final now = DateTime.now();
    final current = DateTime(now.year, now.month, 10);
    final previous = DateTime(now.year, now.month - 1, 10);
    final repository = FakeActivityRepository(
      activitiesValue: [
        _activity('current-activity', current),
        _activity('previous-activity', previous),
      ],
    );
    final container = _container(repository);
    addTearDown(container.dispose);

    var rows = await _rows(container);
    expect(rows.map((row) => row.id), ['current-activity']);

    container.read(activityFilterProvider.notifier).setMonth(previous);
    rows = await _rows(container);
    expect(rows.map((row) => row.id), ['previous-activity']);
  });

  test('invalidating the list keeps the visible month filter', () async {
    final now = DateTime.now();
    final previous = DateTime(now.year, now.month - 1, 10);
    final repository = FakeActivityRepository(
      activitiesValue: [
        _activity('current-activity', DateTime(now.year, now.month, 10)),
        _activity('previous-activity', previous),
      ],
    );
    final container = _container(repository);
    addTearDown(container.dispose);

    container.read(activityFilterProvider.notifier).setMonth(previous);
    var rows = await _rows(container);
    expect(rows.map((row) => row.id), ['previous-activity']);

    final loads = repository.activityLoads;
    container.invalidate(activityListProvider);
    rows = await _rows(container);

    expect(rows.map((row) => row.id), ['previous-activity']);
    expect(repository.activityLoads, greaterThan(loads));
  });

  test('an unchanged month does not refetch', () async {
    final now = DateTime.now();
    final repository = FakeActivityRepository(
      activitiesValue: [
        _activity('current-activity', DateTime(now.year, now.month, 10)),
      ],
    );
    final container = _container(repository);
    addTearDown(container.dispose);

    await _rows(container);
    final loads = repository.activityLoads;

    container
        .read(activityFilterProvider.notifier)
        .setMonth(DateTime(now.year, now.month));
    await Future<void>.delayed(Duration.zero);

    expect(repository.activityLoads, loads);
  });

  test('resetToCurrentMonth restores the month and clears the status', () {
    final now = DateTime.now();
    final repository = FakeActivityRepository();
    final container = _container(repository);
    addTearDown(container.dispose);

    final controller = container.read(activityFilterProvider.notifier);
    controller.setMonth(DateTime(now.year, now.month - 1));
    controller.setStatus(ActivityStatus.completed);
    controller.resetToCurrentMonth();

    final query = container.read(activityFilterProvider);
    expect(query.month.year, now.year);
    expect(query.month.month, now.month);
    expect(query.status, isNull);
  });

  testWidgets('re-entering the activity page starts on the current month', (
    tester,
  ) async {
    final now = DateTime.now();
    final previous = DateTime(now.year, now.month - 1, 10);
    final repository = FakeActivityRepository(
      activitiesValue: [
        _activity('current-activity', DateTime(now.year, now.month, 10)),
        _activity('previous-activity', previous),
      ],
    );
    final container = _container(repository);
    addTearDown(container.dispose);

    // Simulate a filter picked during an earlier visit.
    container.read(activityFilterProvider.notifier).setMonth(previous);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          debugShowCheckedModeBanner: false,
          home: const ActivityPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final query = container.read(activityFilterProvider);
    expect(query.month.year, now.year);
    expect(query.month.month, now.month);
    expect(find.text('current-activity'), findsWidgets);
    expect(find.text('previous-activity'), findsNothing);
  });
}
