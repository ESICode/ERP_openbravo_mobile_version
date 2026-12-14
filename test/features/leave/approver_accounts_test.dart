import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/features/auth/domain/entities/auth_session.dart';
import 'package:hr_app/features/auth/presentation/state/auth_controller.dart';
import 'package:hr_app/features/leave/leave_providers.dart';

import 'fake_leave_repository.dart';

AuthSession _session({String? email, required String username}) {
  return AuthSession(
    userId: 'user-1',
    username: username,
    displayName: 'Approver',
    email: email,
  );
}

void main() {
  test('the leave chain accounts are approvers', () {
    const accounts = {
      'syahono@exmp.com': ApproverRole.atasan,
      'sambal@exmp.com': ApproverRole.atasan,
      'haras@exmp.com': ApproverRole.hr,
    };

    for (final entry in accounts.entries) {
      final session = _session(email: entry.key, username: entry.key);
      expect(isApproverAccount(session), isTrue);
      expect(approverRoleFor(entry.key), entry.value);
    }
  });

  test('matches usernames when the token has no email claim', () {
    expect(isApproverAccount(_session(username: 'haras')), isTrue);
    expect(isApproverAccount(_session(username: 'syahono')), isTrue);
    expect(isApproverAccount(_session(username: 'sambal')), isTrue);
  });

  test('other accounts are not on the allowlist', () {
    final session = _session(email: 'jovi@exmp.com', username: 'jovi');
    expect(isApproverAccount(session), isFalse);
    expect(approverRoleFor('jovi@exmp.com'), ApproverRole.atasan);
  });

  test('the provider short-circuits for an allowlisted account', () async {
    final container = ProviderContainer.test(
      overrides: [
        currentSessionProvider.overrideWithValue(
          _session(email: 'haras@exmp.com', username: 'haras@exmp.com'),
        ),
        leaveRepositoryProvider.overrideWithValue(FakeLeaveRepository()),
      ],
    );

    expect(await container.read(isApproverProvider.future), isTrue);
    expect(container.read(approverRoleProvider), ApproverRole.hr);
  });

  test('an empty queue keeps other accounts out', () async {
    final container = ProviderContainer.test(
      overrides: [
        currentSessionProvider.overrideWithValue(
          _session(email: 'jovi@exmp.com', username: 'jovi'),
        ),
        leaveRepositoryProvider.overrideWithValue(FakeLeaveRepository()),
      ],
    );

    expect(await container.read(isApproverProvider.future), isFalse);
  });
}
