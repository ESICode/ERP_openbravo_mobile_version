import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/features/auth/domain/entities/auth_session.dart';
import 'package:hr_app/features/auth/presentation/state/auth_controller.dart';
import 'package:hr_app/features/leave/domain/entities/leave_request.dart';
import 'package:hr_app/features/leave/leave_providers.dart';

import 'fake_leave_repository.dart';

const _me = AuthSession(
  userId: '42',
  username: 'syahono@exmp.com',
  displayName: 'Syahono',
);

LeaveRequest _request(String id, {String ownerId = '42'}) {
  return LeaveRequest(
    id: id,
    title: 'Cuti tahunan',
    status: LeaveStatus.pending,
    submittedAt: DateTime(2026, 11, 20, 8),
    startDate: DateTime(2026, 11, 24),
    endDate: DateTime(2026, 11, 24),
    totalDays: 1,
    reason: 'Keperluan keluarga',
    ownerId: ownerId,
  );
}

ProviderContainer _container(FakeLeaveRepository repository, {String? userId}) {
  return ProviderContainer(
    overrides: [
      leaveRepositoryProvider.overrideWithValue(repository),
      currentSessionProvider.overrideWithValue(
        userId == null
            ? _me
            : AuthSession(
                userId: userId,
                username: 'other@exmp.com',
                displayName: 'Other',
              ),
      ),
    ],
  );
}

void main() {
  test('keeps only the signed-in user\'s rows', () async {
    final repository = FakeLeaveRepository(
      requests: [
        _request('mine'),
        _request('theirs', ownerId: '99'),
      ],
    );
    final container = _container(repository);
    addTearDown(container.dispose);

    final rows = await container.read(leaveRequestsProvider.future);

    expect(rows.map((row) => row.id), ['mine']);
  });

  test('drops rows without an owner', () async {
    final repository = FakeLeaveRepository(
      requests: [
        _request('mine'),
        _request('unknown', ownerId: ''),
      ],
    );
    final container = _container(repository);
    addTearDown(container.dispose);

    final rows = await container.read(leaveRequestsProvider.future);

    // `adUserId` is part of the documented DTO, so a row without one cannot be
    // proven to belong to the signed-in user.
    expect(rows.map((row) => row.id), ['mine']);
  });

  test('drops malformed rows with an empty id', () async {
    final repository = FakeLeaveRepository(
      requests: [_request(''), _request('mine')],
    );
    final container = _container(repository);
    addTearDown(container.dispose);

    final rows = await container.read(leaveRequestsProvider.future);

    expect(rows.map((row) => row.id), ['mine']);
  });

  test('returns nothing when the API sends no rows', () async {
    final repository = FakeLeaveRepository();
    final container = _container(repository);
    addTearDown(container.dispose);

    final rows = await container.read(leaveRequestsProvider.future);

    expect(rows, isEmpty);
  });

  test('setQuery ignores an unchanged filter', () async {
    final repository = FakeLeaveRepository(requests: [_request('mine')]);
    final container = _container(repository);
    addTearDown(container.dispose);

    await container.read(leaveRequestsProvider.future);
    final controller = container.read(leaveRequestsProvider.notifier);

    await controller.setQuery(controller.query);

    expect(repository.myRequestLoads, 1);
    expect(container.read(leaveRequestsProvider).value, hasLength(1));
  });

  test('setQuery with force refetches the unchanged filter', () async {
    final repository = FakeLeaveRepository(requests: [_request('mine')]);
    final container = _container(repository);
    addTearDown(container.dispose);

    await container.read(leaveRequestsProvider.future);
    final controller = container.read(leaveRequestsProvider.notifier);

    await controller.setQuery(controller.query, force: true);

    expect(repository.myRequestLoads, 2);
    expect(container.read(leaveRequestsProvider).value, hasLength(1));
  });

  test('refetches and re-filters when the signed-in account changes', () async {
    var session = _me;
    final repositoryRows = <LeaveRequest>[_request('mine')];
    final repository = FakeLeaveRepository(requests: repositoryRows);
    final container = ProviderContainer(
      overrides: [
        leaveRepositoryProvider.overrideWithValue(repository),
        currentSessionProvider.overrideWith((ref) => session),
      ],
    );
    addTearDown(container.dispose);

    expect(
      (await container.read(leaveRequestsProvider.future)).map((row) => row.id),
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

    final rows = await container.read(leaveRequestsProvider.future);

    // The list must not keep the previous account's cached row.
    expect(repository.myRequestLoads, 2);
    expect(rows.map((row) => row.id), ['theirs']);
  });
}
