import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/app/theme/app_theme.dart';
import 'package:hr_app/core/error/failure.dart';
import 'package:hr_app/core/l10n/app_strings.dart';
import 'package:hr_app/features/announcements/announcements_providers.dart';
import 'package:hr_app/features/announcements/domain/entities/announcement.dart';
import 'package:hr_app/features/announcements/presentation/pages/announcement_detail_page.dart';
import 'package:hr_app/features/announcements/presentation/pages/announcements_page.dart';
import 'package:hr_app/features/auth/domain/entities/auth_session.dart';
import 'package:hr_app/features/auth/presentation/state/auth_controller.dart';

import 'fake_announcement_repository.dart';

const _me = AuthSession(
  userId: '1',
  username: 'jovi@edifly-si.com',
  displayName: 'Jovi',
);

Widget _app(Widget child, FakeAnnouncementRepository repository) {
  return ProviderScope(
    overrides: [
      announcementRepositoryProvider.overrideWithValue(repository),
      currentSessionProvider.overrideWithValue(_me),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      debugShowCheckedModeBanner: false,
      home: child,
    ),
  );
}

Announcement _announcement({
  String id = 'ann-1',
  String title = 'Perubahan jam kerja',
  String description = 'Jam kerja berubah mulai 1 Desember.',
  String category = 'Kebijakan',
  String organization = 'PT Contoh Sejahtera',
  bool active = true,
}) {
  return Announcement(
    id: id,
    title: title,
    description: description,
    categoryTitle: category,
    organizationName: organization,
    active: active,
    startDate: DateTime(2026, 11, 25),
    endDate: DateTime(2026, 12, 5),
    createdAt: DateTime(2026, 11, 20),
    createdBy: 'HRD',
  );
}

void main() {
  testWidgets('announcement list renders the card details', (tester) async {
    final repository = FakeAnnouncementRepository(
      announcementsValue: [_announcement()],
    );

    await tester.pumpWidget(_app(const AnnouncementsPage(), repository));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.announcementsPageTitle), findsOneWidget);
    expect(find.text(AppStrings.announcementsListTitle), findsOneWidget);
    expect(find.text('Perubahan jam kerja'), findsOneWidget);
    expect(find.text('Kebijakan'), findsOneWidget);
    expect(find.text(AppStrings.announcementActive), findsOneWidget);
    expect(find.textContaining('PT Contoh Sejahtera'), findsOneWidget);
    expect(find.text('Jam kerja berubah mulai 1 Desember.'), findsOneWidget);
    expect(repository.listLoads, 1);
  });

  testWidgets('announcement list shows the empty state', (tester) async {
    final repository = FakeAnnouncementRepository();

    await tester.pumpWidget(_app(const AnnouncementsPage(), repository));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.announcementEmpty), findsOneWidget);
  });

  testWidgets('announcement list shows the failure message', (tester) async {
    final repository = FakeAnnouncementRepository(
      listFailure: const ServerFailure('Pengumuman gagal dimuat.'),
    );

    await tester.pumpWidget(_app(const AnnouncementsPage(), repository));
    await tester.pumpAndSettle();

    expect(find.text('Pengumuman gagal dimuat.'), findsOneWidget);
    expect(find.text(AppStrings.tryAgain), findsOneWidget);
  });

  testWidgets('announcement detail uses the detail endpoint', (tester) async {
    final repository = FakeAnnouncementRepository(detailValue: _announcement());

    await tester.pumpWidget(
      _app(const AnnouncementDetailPage(id: 'ann-1'), repository),
    );
    await tester.pumpAndSettle();

    expect(repository.lastDetailId, 'ann-1');
    expect(find.text(AppStrings.announcementDetailTitle), findsOneWidget);
    expect(find.text('Perubahan jam kerja'), findsOneWidget);
    expect(find.text(AppStrings.announcementInfoSection), findsOneWidget);
    // Status and category moved into the info table.
    expect(find.text(AppStrings.announcementStatusLabel), findsOneWidget);
    expect(find.text(AppStrings.announcementActive), findsOneWidget);
    expect(find.text(AppStrings.announcementCategoryLabel), findsOneWidget);
    expect(find.text(AppStrings.announcementOrganizationLabel), findsOneWidget);
    expect(find.text(AppStrings.announcementCreatedByLabel), findsOneWidget);
    expect(find.text('HRD'), findsOneWidget);
    expect(
      find.text(AppStrings.announcementDescriptionSection),
      findsOneWidget,
    );
    expect(find.text('Jam kerja berubah mulai 1 Desember.'), findsOneWidget);
  });

  testWidgets('a wildcard organization is hidden in the list and detail', (
    tester,
  ) async {
    final announcement = _announcement(organization: '*');

    await tester.pumpWidget(
      _app(
        const AnnouncementsPage(),
        FakeAnnouncementRepository(announcementsValue: [announcement]),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('*'), findsNothing);
    expect(find.textContaining('PT Contoh Sejahtera'), findsNothing);
    expect(find.text('Kebijakan'), findsOneWidget);

    await tester.pumpWidget(
      _app(
        const AnnouncementDetailPage(id: 'ann-1'),
        FakeAnnouncementRepository(detailValue: announcement),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.announcementOrganizationLabel), findsNothing);
    expect(find.text('*'), findsNothing);
  });

  testWidgets('announcement detail shows the not-found failure', (
    tester,
  ) async {
    final repository = FakeAnnouncementRepository(
      detailFailure: const NotFoundFailure(AppStrings.announcementNotFound),
    );

    await tester.pumpWidget(
      _app(const AnnouncementDetailPage(id: 'missing'), repository),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.announcementNotFound), findsOneWidget);
    expect(find.text(AppStrings.tryAgain), findsOneWidget);
  });
}
