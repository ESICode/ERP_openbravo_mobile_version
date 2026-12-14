import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/features/auth/domain/entities/auth_session.dart';
import 'package:hr_app/features/auth/presentation/state/auth_controller.dart';
import 'package:hr_app/features/overtime/domain/entities/overtime_request.dart';
import 'package:hr_app/features/overtime/overtime_providers.dart';

import 'fake_overtime_repository.dart';

const _me = AuthSession(
  userId: '42',
  username: 'syahono@exmp.com',
  displayName: 'Syahono',
);

OvertimeRequest _request(String id, {String ownerId = '42'}) {
  return OvertimeRequest(
    id: id,
    status: OvertimeStatus.pending,
    date: DateTime(2026, 11, 24),
    title: 'Lembur produksi',
    duration: const Duration(hours: 2),
    breakDuration: Duration.zero,
    reason: 'Menyelesaikan target',
    submittedAt: DateTime(2026, 11, 20, 8),
    ownerId: ownerId,
  );
}

ProviderContainer _container(FakeOvertimeRepository repository) {
  return ProviderContainer(
    overrides: [
      overtimeRepositoryProvider.overrideWithValue(repository),
      currentSessionProvider.overrideWithValue(_me),
    ],
  );
}

void main() {
  test('keeps only the signed-in user\'s rows', () async {
    final repository = FakeOvertimeRepository(
      requests: [
        _request('mine'),
        _request('theirs', ownerId: '99'),
      ],
    );
    final container = _container(repository);
    addTearDown(container.dispose);

    final rows = await container.read(overtimeRequestsProvider.future);

    expect(rows.map((row) => row.id), ['mine']);
  });

  test('drops malformed rows with an empty id', () async {
    final repository = FakeOvertimeRepository(
      requests: [_request(''), _request('mine')],
    );
    final container = _container(repository);
    addTearDown(container.dispose);

    final rows = await container.read(overtimeRequestsProvider.future);

    expect(rows.map((row) => row.id), ['mine']);
  });

  test('drops rows without an owner', () async {
    final repository = FakeOvertimeRepository(
      requests: [
        _request('mine'),
        _request('unknown', ownerId: ''),
      ],
    );
    final container = _container(repository);
    addTearDown(container.dispose);

    final rows = await container.read(overtimeRequestsProvider.future);

    expect(rows.map((row) => row.id), ['mine']);
  });

  test('setQuery ignores an unchanged filter', () async {
    final repository = FakeOvertimeRepository(requests: [_request('mine')]);
    final container = _container(repository);
    addTearDown(container.dispose);

    await container.read(overtimeRequestsProvider.future);
    final controller = container.read(overtimeRequestsProvider.notifier);

    await controller.setQuery(controller.query);

    final now = DateTime.now();
    expect(repository.lastMonth, DateTime(now.year, now.month));
    expect(repository.myRequestLoads, 1);
    expect(container.read(overtimeRequestsProvider).value, hasLength(1));
  });

  test('refetches and re-filters when the signed-in account changes', () async {
    var session = _me;
    final repositoryRows = <OvertimeRequest>[_request('mine')];
    final repository = FakeOvertimeRepository(requests: repositoryRows);
    final container = ProviderContainer(
      overrides: [
        overtimeRepositoryProvider.overrideWithValue(repository),
        currentSessionProvider.overrideWith((ref) => session),
      ],
    );
    addTearDown(container.dispose);

    expect(
      (await container.read(overtimeRequestsProvider.future))
          .map((row) => row.id),
      ['mine'],
    );
    expect(repository.myRequestLoads, 1);

    session = const AuthSession(
      userId: '99',
      username: 'other@exmp.com',
      displayName: 'Other',
    );
    repositoryRows
      ..clear()
      ..addAll([_request('mine'), _request('theirs', ownerId: '99')]);
    container.invalidate(currentSessionProvider);
    await container.pump();

    final rows = await container.read(overtimeRequestsProvider.future);

    expect(repository.myRequestLoads, 2);
    expect(rows.map((row) => row.id), ['theirs']);
  });
}
