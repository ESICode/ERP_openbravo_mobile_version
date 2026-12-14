import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/app/providers.dart';
import 'package:hr_app/app/theme/app_theme.dart';
import 'package:hr_app/core/l10n/app_strings.dart';
import 'package:hr_app/core/services/download_history.dart';
import 'package:hr_app/core/services/file_opener.dart';
import 'package:hr_app/core/storage/key_value_store.dart';
import 'package:hr_app/features/downloads/downloads_providers.dart';
import 'package:hr_app/features/downloads/presentation/pages/downloads_page.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _FakeFileOpener implements FileOpener {
  _FakeFileOpener({this.result = true});

  bool result;
  String? location;
  String? extension;
  int calls = 0;

  @override
  Future<bool> open({
    required String location,
    required String extension,
  }) async {
    calls++;
    this.location = location;
    this.extension = extension;
    return result;
  }
}

void main() {
  late DownloadHistoryStore history;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    history = DownloadHistoryStore(KeyValueStore());
  });

  ProviderContainer containerFor(_FakeFileOpener opener) {
    return ProviderContainer.test(
      overrides: [
        downloadHistoryProvider.overrideWithValue(history),
        fileOpenerProvider.overrideWithValue(opener),
      ],
    );
  }

  Widget appFor(ProviderContainer container) {
    return UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        debugShowCheckedModeBanner: false,
        home: const DownloadsPage(),
      ),
    );
  }

  testWidgets('shows the empty state when nothing was downloaded', (
    tester,
  ) async {
    final container = containerFor(_FakeFileOpener());

    await tester.pumpWidget(appFor(container));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.downloadsEmpty), findsOneWidget);
  });

  testWidgets('lists saved files newest first', (tester) async {
    await history.record(
      DownloadedFile(
        name: 'Laporan',
        extension: 'pdf',
        location: 'content://downloads/Laporan.pdf',
        savedAt: DateTime(2026, 11, 22),
        sizeBytes: 2048,
      ),
    );
    await history.record(
      DownloadedFile(
        name: 'Bukti',
        extension: 'jpg',
        location: 'content://downloads/Bukti.jpg',
        savedAt: DateTime(2026, 11, 23),
        sizeBytes: 1024,
      ),
    );
    final container = containerFor(_FakeFileOpener());

    await tester.pumpWidget(appFor(container));
    await tester.pumpAndSettle();

    expect(find.text('Bukti.jpg'), findsOneWidget);
    expect(find.text('Laporan.pdf'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Bukti.jpg')).dy,
      lessThan(tester.getTopLeft(find.text('Laporan.pdf')).dy),
    );
  });

  testWidgets('opens the tapped file through the platform channel', (
    tester,
  ) async {
    await history.record(
      DownloadedFile(
        name: 'Surat',
        extension: 'pdf',
        location: 'content://downloads/Surat.pdf',
        savedAt: DateTime(2026, 11, 23),
      ),
    );
    final opener = _FakeFileOpener();
    final container = containerFor(opener);

    await tester.pumpWidget(appFor(container));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Surat.pdf'));
    await tester.pumpAndSettle();

    expect(opener.calls, 1);
    expect(opener.location, 'content://downloads/Surat.pdf');
    expect(opener.extension, 'pdf');
  });

  testWidgets('shows a local message when no app can open the file', (
    tester,
  ) async {
    await history.record(
      DownloadedFile(
        name: 'Surat',
        extension: 'pdf',
        location: 'content://downloads/Surat.pdf',
        savedAt: DateTime(2026, 11, 23),
      ),
    );
    final container = containerFor(_FakeFileOpener(result: false));

    await tester.pumpWidget(appFor(container));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Surat.pdf'));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.downloadsOpenFailed), findsOneWidget);
  });
}
