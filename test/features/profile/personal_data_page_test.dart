import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/app/theme/app_theme.dart';
import 'package:hr_app/core/error/failure.dart';
import 'package:hr_app/core/l10n/app_strings.dart';
import 'package:hr_app/features/auth/domain/entities/auth_session.dart';
import 'package:hr_app/features/auth/presentation/state/auth_controller.dart';
import 'package:hr_app/features/profile/domain/entities/employee_profile.dart';
import 'package:hr_app/features/profile/presentation/pages/personal_data_page.dart';
import 'package:hr_app/features/profile/presentation/state/profile_controller.dart';
import 'package:hr_app/features/profile/presentation/widgets/profile_form_card.dart';
import 'package:hr_app/features/profile/profile_providers.dart';

import 'fake_profile_repository.dart';

const _session = AuthSession(
  userId: '73A6A88BCB934BC18F5C95999D03E9E7',
  username: 'syelly@exmp.com',
  displayName: 'Syelly Nawilna',
);

ProviderContainer _container({bool filled = false}) {
  final container = ProviderContainer.test(
    overrides: [
      currentSessionProvider.overrideWithValue(_session),
      // Keeps the page tests off the network; the fallback keeps the
      // session-seeded values when no API value is supplied.
      profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
    ],
  );
  if (filled) {
    final controller = container.read(profileControllerProvider.notifier);
    final personal = container
        .read(profileControllerProvider)
        .personal
        .copyWith(
          nik: '6473875203980001',
          npwp: '6473875203980001',
          birthPlace: 'Sukoharjo',
          birthDate: DateTime(2004, 4, 10),
          gender: 'Perempuan',
          religion: 'Islam',
          bloodType: 'AB',
        );
    controller.savePersonal(personal);
  }
  return container;
}

Widget _app(ProviderContainer container) {
  return UncontrolledProviderScope(
    container: container,
    child: MaterialApp(
      theme: AppTheme.light,
      debugShowCheckedModeBanner: false,
      locale: const Locale('id'),
      supportedLocales: const [Locale('id')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const PersonalDataPage(),
    ),
  );
}

/// The page has ten rows plus the save button; a tall surface keeps every row
/// mounted so the finders can reach the lower fields.
void _useTallPhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('shows the login identity and employee data as editable fields', (
    tester,
  ) async {
    _useTallPhone(tester);
    final container = _container();

    await tester.pumpWidget(_app(container));
    await tester.pumpAndSettle();

    expect(find.byType(ProfileTextField), findsNWidgets(6));
    expect(find.byType(TextField), findsNWidgets(6));

    // `Nama lengkap` is seeded from the login response's `data.name`.
    expect(find.text('Syelly Nawilna'), findsOneWidget);

    // `email` is null in the login response, so the username is shown instead.
    expect(find.text(AppStrings.accountEmailLabel), findsOneWidget);
    expect(find.text('syelly@exmp.com'), findsOneWidget);

    expect(find.text(AppStrings.userIdLabel), findsOneWidget);
    expect(find.text('73A6A88BCB934BC18F5C95999D03E9E7'), findsOneWidget);

    // The employee record is not fetched yet, so the remaining identity fields
    // start empty instead of showing demo values.
    expect(find.text(AppStrings.nikLabel), findsOneWidget);
    expect(find.text(AppStrings.npwpLabel), findsOneWidget);
    expect(find.text(AppStrings.birthPlaceLabel), findsOneWidget);
    expect(find.text(AppStrings.genderLabel), findsOneWidget);
    expect(find.text(AppStrings.religionLabel), findsOneWidget);
    expect(find.text(AppStrings.bloodTypeLabel), findsOneWidget);

    expect(find.text(AppStrings.saveChanges), findsOneWidget);
  });

  testWidgets('saves edits and updates the shared display name', (
    tester,
  ) async {
    _useTallPhone(tester);
    final container = _container(filled: true);

    await tester.pumpWidget(_app(container));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'Budi Santoso');
    await tester.tap(find.text(AppStrings.saveChanges));
    await tester.pumpAndSettle();

    expect(
      container.read(profileControllerProvider).personal.fullName,
      'Budi Santoso',
    );
    expect(container.read(profileFullNameProvider), 'Budi Santoso');
    expect(find.text(AppStrings.saveSuccess), findsOneWidget);
  });

  testWidgets('blocks an incomplete save and keeps the old values', (
    tester,
  ) async {
    _useTallPhone(tester);
    final container = _container();

    await tester.pumpWidget(_app(container));
    await tester.pumpAndSettle();

    // TextField index 1 is `Email`.
    await tester.enterText(find.byType(TextField).at(1), '');
    await tester.tap(find.text(AppStrings.saveChanges));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.saveErrorTitle), findsOneWidget);
    expect(find.text(AppStrings.notFilled), findsWidgets);
    expect(
      container.read(profileControllerProvider).personal.fullName,
      'Syelly Nawilna',
    );

    await tester.tap(find.text(AppStrings.close));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.saveErrorTitle), findsNothing);
  });

  testWidgets('selects an option from the gender sheet', (tester) async {
    _useTallPhone(tester);
    final container = _container();

    await tester.pumpWidget(_app(container));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.genderLabel));
    await tester.pumpAndSettle();
    expect(find.text('Laki-laki'), findsOneWidget);

    await tester.tap(find.text('Laki-laki'));
    await tester.pumpAndSettle();

    expect(find.text('Laki-laki'), findsOneWidget);
    expect(find.text('Perempuan'), findsNothing);
  });

  testWidgets('loads the employee record from the API', (tester) async {
    _useTallPhone(tester);
    final repository = FakeProfileRepository(
      value: EmployeeProfile(
        personal: PersonalData(
          fullName: 'Budi Santoso',
          email: 'budi@company.com',
          userId: 'budi.santoso',
          nik: '6473875203980001',
          npwp: '012345678901234',
          birthPlace: 'Sukoharjo',
          birthDate: DateTime(2004, 4, 10),
          gender: 'Laki-laki',
          religion: 'Islam',
          bloodType: 'O',
        ),
        contact: const ContactAddress(
          companyEmail: 'budi@company.com',
          personalEmail: '',
          phone: '',
          ktpAddress: '',
          domicileAddress: '',
        ),
        emergency: const EmergencyContact(
          name: '',
          phone: '',
          relationship: '',
          address: '',
        ),
        bankAccount: const BankAccount(
          bankName: '',
          accountNumber: '',
          accountHolderName: '',
        ),
        employment: const EmploymentData(
          employeeId: 'EMP-001',
          position: '',
          department: '',
          workLocation: '',
          employmentStatus: '',
          joinDate: null,
          supervisor: '',
        ),
      ),
    );
    final container = ProviderContainer.test(
      overrides: [
        currentSessionProvider.overrideWithValue(_session),
        profileRepositoryProvider.overrideWithValue(repository),
      ],
    );

    await tester.pumpWidget(_app(container));
    await tester.pumpAndSettle();

    expect(repository.calls, 1);
    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('budi@company.com'), findsOneWidget);
    expect(find.text('budi.santoso'), findsOneWidget);
    expect(find.text('6473875203980001'), findsOneWidget);
    expect(find.text('012345678901234'), findsOneWidget);
    expect(find.text('Sukoharjo'), findsOneWidget);
    expect(
      find.text(AppStrings.formatDate(DateTime(2004, 4, 10))),
      findsOneWidget,
    );
    expect(find.text('Laki-laki'), findsOneWidget);
    expect(find.text('Islam'), findsOneWidget);
    expect(find.text('O'), findsOneWidget);

    // The shared identity providers receive the API record too.
    expect(container.read(profileFullNameProvider), 'Budi Santoso');
    expect(container.read(profileEmployeeIdProvider), 'EMP-001');
  });

  testWidgets('shows the API error and keeps the form available', (
    tester,
  ) async {
    _useTallPhone(tester);
    final repository = FakeProfileRepository(
      failure: const ServerFailure('Profil sedang tidak tersedia.'),
    );
    final container = ProviderContainer.test(
      overrides: [
        currentSessionProvider.overrideWithValue(_session),
        profileRepositoryProvider.overrideWithValue(repository),
      ],
    );

    await tester.pumpWidget(_app(container));
    await tester.pumpAndSettle();

    expect(find.text('Profil sedang tidak tersedia.'), findsOneWidget);
    expect(find.text(AppStrings.tryAgain), findsOneWidget);
    expect(find.byType(ProfileTextField), findsNWidgets(6));
    expect(find.text('Syelly Nawilna'), findsOneWidget);

    await tester.tap(find.text(AppStrings.tryAgain));
    await tester.pumpAndSettle();
    expect(repository.calls, 2);
  });
}
