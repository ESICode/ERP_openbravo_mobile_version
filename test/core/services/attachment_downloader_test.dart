import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/core/config/env.dart';
import 'package:hr_app/core/network/endpoints/file_endpoints.dart';
import 'package:hr_app/core/notifications/local_notification_service.dart';
import 'package:hr_app/core/services/attachment_downloader.dart';
import 'package:hr_app/core/services/download_history.dart';
import 'package:hr_app/core/storage/key_value_store.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// Serves fixed bytes and records the request so tests can assert the URL.
class _StubAdapter implements HttpClientAdapter {
  _StubAdapter({required this.body, this.contentType = 'application/pdf'});

  final List<int> body;
  final String contentType;
  RequestOptions? request;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
    return ResponseBody.fromBytes(
      body,
      200,
      headers: {
        Headers.contentTypeHeader: [contentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// Streams the body in chunks so Dio's `onReceiveProgress` reports a partial
/// download before the final 100%.
class _ChunkedAdapter implements HttpClientAdapter {
  _ChunkedAdapter({required this.chunks, required this.total});

  final List<List<int>> chunks;
  final int total;
  RequestOptions? request;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
    return ResponseBody(
      Stream.fromIterable(chunks.map(Uint8List.fromList)),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/pdf'],
        Headers.contentLengthHeader: ['$total'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// Records the download notifications instead of touching the Android plugin.
class _FakeNotifications extends LocalNotificationService {
  final List<String> events = [];
  String? completedLocation;
  String? completedExtension;

  @override
  Future<void> showDownloadStarted(String fileName) async {
    events.add('started:$fileName');
  }

  @override
  Future<void> showDownloadProgress(
    String fileName, {
    required int received,
    required int total,
  }) async {
    events.add('progress:$fileName:$received/$total');
  }

  @override
  Future<void> showDownloadComplete(
    String fileName, {
    String? location,
    String? extension,
  }) async {
    completedLocation = location;
    completedExtension = extension;
    events.add('complete:$fileName');
  }

  @override
  Future<void> showDownloadFailed(String fileName) async {
    events.add('failed:$fileName');
  }
}

void main() {
  test(
    'downloads from the configured files endpoint and saves the bytes',
    () async {
      final adapter = _StubAdapter(body: const [1, 2, 3]);
      final dio = Dio(BaseOptions(baseUrl: 'http://192.168.242.47:8081'))
        ..httpClientAdapter = adapter;
      Uint8List? savedBytes;
      String? savedName;
      String? savedExtension;

      final downloader = AttachmentDownloader(
        dio: dio,
        save: ({required bytes, required name, required extension}) async {
          savedBytes = bytes;
          savedName = name;
          savedExtension = extension;
          return '/storage/emulated/0/Download/$name.$extension';
        },
      );

      final saved = await downloader.download(
        name: 'Surat Dokter.pdf',
        // The API can send an absolute URL for another host (localhost here).
        url: 'http://localhost:9999/api/files/Surat%20Dokter.pdf',
      );

      expect(saved, isTrue);
      expect(
        adapter.request!.uri.toString(),
        'http://192.168.242.47:8081/api/files/Surat%20Dokter.pdf',
      );
      expect(adapter.request!.headers['Accept'], '*/*');
      expect(savedBytes, const [1, 2, 3]);
      expect(savedName, 'Surat Dokter');
      expect(savedExtension, 'pdf');
    },
  );

  test('a name alone reaches the files endpoint', () async {
    final adapter = _StubAdapter(body: const [7]);
    final dio = Dio(BaseOptions(baseUrl: 'http://192.168.242.47:8081'))
      ..httpClientAdapter = adapter;
    final downloader = AttachmentDownloader(
      dio: dio,
      save: ({required bytes, required name, required extension}) async => name,
    );

    expect(await downloader.download(name: 'att_1.pdf'), isTrue);
    expect(adapter.request!.uri.path, '/api/files/att_1.pdf');
  });

  test('an in-memory file never hits the network', () async {
    final adapter = _StubAdapter(body: const [1]);
    final dio = Dio(BaseOptions(baseUrl: 'http://192.168.242.47:8081'))
      ..httpClientAdapter = adapter;
    Uint8List? savedBytes;
    final notifications = _FakeNotifications();
    final downloader = AttachmentDownloader(
      dio: dio,
      notifications: notifications,
      save: ({required bytes, required name, required extension}) async {
        savedBytes = bytes;
        return 'saved';
      },
    );

    expect(
      await downloader.download(
        name: 'att_1.pdf',
        bytes: Uint8List.fromList(const [9, 8]),
      ),
      isTrue,
    );
    expect(adapter.request, isNull);
    expect(savedBytes, const [9, 8]);
    // An in-memory save is instant; there is no download to show.
    expect(notifications.events, isEmpty);
  });

  test('a JSON error envelope is rejected instead of saved', () async {
    final adapter = _StubAdapter(
      body: utf8.encode('{"status":"error"}'),
      contentType: 'application/json;charset=UTF-8',
    );
    final dio = Dio(BaseOptions(baseUrl: 'http://192.168.242.47:8081'))
      ..httpClientAdapter = adapter;
    var saved = false;
    final notifications = _FakeNotifications();
    final downloader = AttachmentDownloader(
      dio: dio,
      notifications: notifications,
      save: ({required bytes, required name, required extension}) async {
        saved = true;
        return 'saved';
      },
    );

    expect(await downloader.download(name: 'att_1.pdf'), isFalse);
    expect(saved, isFalse);
    expect(notifications.events, ['started:att_1.pdf', 'failed:att_1.pdf']);
  });

  test('a server download posts progress and completion', () async {
    final adapter = _ChunkedAdapter(
      chunks: const [
        [1],
        [2, 3],
      ],
      total: 3,
    );
    final dio = Dio(BaseOptions(baseUrl: 'http://192.168.242.47:8081'))
      ..httpClientAdapter = adapter;
    final notifications = _FakeNotifications();
    final downloader = AttachmentDownloader(
      dio: dio,
      notifications: notifications,
      save: ({required bytes, required name, required extension}) async =>
          'saved',
    );

    expect(await downloader.download(name: 'att_1.pdf'), isTrue);
    expect(notifications.events, [
      'started:att_1.pdf',
      // 1/3 then 3/3; the first chunk alone is not reported as complete.
      'progress:att_1.pdf:1/3',
      'progress:att_1.pdf:3/3',
      'complete:att_1.pdf',
    ]);
  });

  test('a failed download posts the failure notification', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://192.168.242.47:8081'))
      ..httpClientAdapter = _ChunkedAdapter(chunks: const [], total: 0);
    final notifications = _FakeNotifications();
    final downloader = AttachmentDownloader(
      dio: dio,
      notifications: notifications,
      save: ({required bytes, required name, required extension}) async =>
          'saved',
    );

    expect(await downloader.download(name: 'att_1.pdf'), isFalse);
    expect(notifications.events, ['started:att_1.pdf', 'failed:att_1.pdf']);
  });

  test('resolves names from URLs, encoded names and plain names', () {
    expect(
      AttachmentDownloader.resolveFileName(url: '/api/files/att_1.pdf'),
      'att_1.pdf',
    );
    expect(
      AttachmentDownloader.resolveFileName(
        url: 'http://host/api/files/Surat%20Dokter.pdf?x=1#page',
      ),
      'Surat Dokter.pdf',
    );
    expect(
      AttachmentDownloader.resolveFileName(name: 'Surat Dokter.pdf'),
      'Surat Dokter.pdf',
    );
    expect(
      AttachmentDownloader.resolveFileName(url: 'http://host/api/files/'),
      isEmpty,
    );
    expect(AttachmentDownloader.resolveFileName(url: '/api/files/..'), isEmpty);
    expect(AttachmentDownloader.resolveFileName(name: '  '), isEmpty);
    // A stray percent sign is not a percent escape; keep the literal name.
    expect(
      AttachmentDownloader.resolveFileName(name: '100% sure.pdf'),
      '100% sure.pdf',
    );
  });

  test('file URLs encode reserved characters and keep one path segment', () {
    expect(
      FileEndpoints.download('Surat Dokter #1.pdf'),
      '${Env.defaultApiBaseUrl}/api/files/Surat%20Dokter%20%231.pdf',
    );
    expect(
      FileEndpoints.download('folder/att_1.pdf'),
      '${Env.defaultApiBaseUrl}/api/files/att_1.pdf',
    );
  });

  test('splits a file name into a base name and extension', () {
    expect(AttachmentDownloader.splitAttachmentName('Surat_Dokter.pdf'), (
      'Surat_Dokter',
      'pdf',
    ));
    expect(AttachmentDownloader.splitAttachmentName('lampiran'), (
      'lampiran',
      'bin',
    ));
  });

  test('a saved server file is recorded in the download history', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final adapter = _StubAdapter(body: const [1, 2, 3]);
    final dio = Dio(BaseOptions(baseUrl: 'http://192.168.242.47:8081'))
      ..httpClientAdapter = adapter;
    final history = DownloadHistoryStore(KeyValueStore());
    final notifications = _FakeNotifications();
    const location = 'content://downloads/att_1.pdf';
    final downloader = AttachmentDownloader(
      dio: dio,
      notifications: notifications,
      history: history,
      save: ({required bytes, required name, required extension}) async =>
          location,
    );

    expect(await downloader.download(name: 'att_1.pdf'), isTrue);

    final files = await history.load();
    expect(files, hasLength(1));
    expect(files.single.name, 'att_1');
    expect(files.single.extension, 'pdf');
    expect(files.single.location, location);
    expect(files.single.sizeBytes, 3);
    // The notification carries the same location so a future deep link could
    // open the file directly.
    expect(notifications.completedLocation, location);
    expect(notifications.completedExtension, 'pdf');
  });
}
