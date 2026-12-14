import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/app/theme/app_palette.dart';
import 'package:hr_app/app/theme/app_theme.dart';
import 'package:hr_app/core/l10n/app_strings.dart';
import 'package:hr_app/features/auth/domain/entities/auth_session.dart';
import 'package:hr_app/features/auth/presentation/state/auth_controller.dart';
import 'package:hr_app/features/profile/domain/entities/employee_profile.dart';
import 'package:hr_app/features/profile/presentation/pages/employment_data_page.dart';
import 'package:hr_app/features/profile/profile_providers.dart';

import 'fake_profile_repository.dart';

const _session = AuthSession(
  userId: '73A6A88BCB934BC18F5C95999D03E9E7',
  username: 'syelly@exmp.com',
  displayName: 'Syelly Nawilna',
);

Widget _app({FakeProfileRepository? repository}) {
  return ProviderScope(
    overrides: [
      currentSessionProvider.overrideWithValue(_session),
      profileRepositoryProvider.overrideWithValue(
        repository ?? FakeProfileRepository(),
      ),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      debugShowCheckedModeBanner: false,
      home: const EmploymentDataPage(),
    ),
  );
}

void main() {
  testWidgets('shows neutral placeholders in gray and stays read-only', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    // The fake returns the session fallback, so the HR-managed fields have no
    // values yet and stay as neutral dashes.
    expect(find.text(_session.userId), findsOneWidget);
    final placeholders = find.text(AppStrings.unknownValue);
    expect(placeholders, findsNWidgets(6));
    for (var index = 0; index < 6; index++) {
      final text = tester.widget<Text>(placeholders.at(index));
      expect(text.style?.color, AppPalette.muted);
    }

    expect(find.byType(TextField), findsNothing);
    expect(find.text(AppStrings.employmentHrdTitle), findsOneWidget);
    expect(find.text(AppStrings.contactHrd), findsOneWidget);
  });

  testWidgets('shows the employee record from the API', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repository = FakeProfileRepository(
      value: blankEmployeeProfile.copyWith(
        employment: EmploymentData(
          employeeId: 'EMP-001',
          position: 'Staff HR',
          department: 'Human Resources',
          workLocation: '',
          employmentStatus: 'Karyawan tetap',
          joinDate: DateTime(2020, 1, 2),
          supervisor: 'Syahono',
        ),
      ),
    );

    await tester.pumpWidget(_app(repository: repository));
    await tester.pumpAndSettle();

    expect(find.text('EMP-001'), findsOneWidget);
    expect(find.text('Staff HR'), findsOneWidget);
    expect(find.text('Human Resources'), findsOneWidget);
    expect(find.text('Karyawan tetap'), findsOneWidget);
    expect(
      find.text(AppStrings.formatDate(DateTime(2020, 1, 2))),
      findsOneWidget,
    );
    expect(find.text('Syahono'), findsOneWidget);
    // Lokasi kerja has no API field, so it stays a neutral dash.
    expect(find.text(AppStrings.unknownValue), findsOneWidget);
  });
}
