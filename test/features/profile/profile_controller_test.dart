import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/features/auth/domain/entities/auth_session.dart';
import 'package:hr_app/features/auth/presentation/state/auth_controller.dart';
import 'package:hr_app/features/profile/domain/entities/employee_profile.dart';
import 'package:hr_app/features/profile/presentation/state/profile_controller.dart';

import 'fake_profile_repository.dart';

const _session = AuthSession(
  userId: '73A6A88BCB934BC18F5C95999D03E9E7',
  username: 'syelly@exmp.com',
  displayName: 'Syelly Nawilna',
);

void main() {
  test('hydrate applies the API profile for the current account', () {
    final container = ProviderContainer.test(
      overrides: [currentSessionProvider.overrideWithValue(_session)],
    );

    container
        .read(profileControllerProvider.notifier)
        .hydrate(
          blankEmployeeProfile.copyWith(
            personal: const PersonalData(
              fullName: 'Budi Santoso',
              userId: 'budi.santoso',
              nik: '6473875203980001',
              npwp: '',
              birthPlace: '',
              birthDate: null,
              gender: '',
              religion: '',
              bloodType: '',
            ),
          ),
          userId: _session.userId,
        );

    final profile = container.read(profileControllerProvider);
    expect(profile.personal.fullName, 'Budi Santoso');
    expect(profile.personal.userId, 'budi.santoso');
    expect(container.read(profileFullNameProvider), 'Budi Santoso');
  });

  test('exposes jabatan from the API profile for the identity card', () {
    final container = ProviderContainer.test(
      overrides: [currentSessionProvider.overrideWithValue(_session)],
    );

    container
        .read(profileControllerProvider.notifier)
        .hydrate(
          blankEmployeeProfile.copyWith(
            employment: const EmploymentData(
              employeeId: 'EMP-01',
              position: 'Staff HR',
              department: 'HRD',
              workLocation: 'Kantor Pusat',
              employmentStatus: 'Tetap',
              supervisor: 'Manager HRD',
            ),
          ),
          userId: _session.userId,
        );

    expect(container.read(profilePositionProvider), 'Staff HR');
  });

  test('hydrate ignores a response that arrives after an account switch', () {
    final container = ProviderContainer.test(
      overrides: [currentSessionProvider.overrideWithValue(_session)],
    );

    container
        .read(profileControllerProvider.notifier)
        .hydrate(
          blankEmployeeProfile.copyWith(
            personal: const PersonalData(
              fullName: 'Orang Lain',
              userId: 'lain',
              nik: '',
              npwp: '',
              birthPlace: '',
              birthDate: null,
              gender: '',
              religion: '',
              bloodType: '',
            ),
          ),
          userId: 'other-user',
        );

    expect(
      container.read(profileControllerProvider).personal.fullName,
      'Syelly Nawilna',
    );
  });
}
