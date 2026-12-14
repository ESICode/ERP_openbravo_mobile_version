import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/core/services/download_history.dart';
import 'package:hr_app/core/storage/key_value_store.dart';
import 'package:hr_app/core/storage/storage_keys.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

DownloadedFile _file(String name, {String? location, DateTime? at}) {
  return DownloadedFile(
    name: name,
    extension: 'pdf',
    location: location ?? 'content://downloads/$name.pdf',
    savedAt: at ?? DateTime(2026, 11, 23, 10, 30),
    sizeBytes: 1024,
  );
}

void main() {
  late KeyValueStore store;
  late DownloadHistoryStore history;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    store = KeyValueStore();
    history = DownloadHistoryStore(store);
  });

  test('starts empty', () async {
    expect(await history.load(), isEmpty);
  });

  test('records the newest file first', () async {
    await history.record(_file('first', at: DateTime(2026, 11, 21)));
    await history.record(_file('second', at: DateTime(2026, 11, 22)));

    final files = await history.load();
    expect(files.map((file) => file.name), ['second', 'first']);
  });

  test(
    'replaces an entry with the same location instead of duplicating',
    () async {
      await history.record(_file('first'));
      await history.record(_file('first', at: DateTime(2026, 11, 24)));

      final files = await history.load();
      expect(files, hasLength(1));
      expect(files.single.savedAt, DateTime(2026, 11, 24));
    },
  );

  test(
    'caps the history at ${DownloadHistoryStore.maxEntries} entries',
    () async {
      for (var i = 0; i < DownloadHistoryStore.maxEntries + 5; i++) {
        await history.record(
          _file('file-$i', location: 'content://downloads/$i.pdf'),
        );
      }

      final files = await history.load();
      expect(files, hasLength(DownloadHistoryStore.maxEntries));
      expect(files.first.name, 'file-${DownloadHistoryStore.maxEntries + 4}');
    },
  );

  test('skips malformed rows instead of hiding the whole history', () async {
    await store.setString(
      StorageKeys.downloadHistory,
      jsonEncode([
        {'name': 'broken'},
        _file('valid').toJson(),
        {'location': 'missing-name', 'savedAt': '2026-11-23T10:30:00.000'},
      ]),
    );

    final files = await history.load();
    expect(files, hasLength(1));
    expect(files.single.name, 'valid');
  });

  test('returns an empty list for unreadable JSON', () async {
    await store.setString(StorageKeys.downloadHistory, 'not-json');
    expect(await history.load(), isEmpty);
  });

  test('displayName includes the extension', () {
    expect(_file('Surat Dokter').displayName, 'Surat Dokter.pdf');
  });
}
