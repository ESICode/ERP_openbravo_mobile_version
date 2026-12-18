import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/core/network/interceptors/offline_cache_interceptor.dart';
import 'package:hr_app/core/network/network_status.dart';
import 'package:hr_app/core/storage/app_database.dart';
import 'package:hr_app/core/storage/response_cache.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _SwitchableAdapter implements HttpClientAdapter {
  _SwitchableAdapter(this.onlineHandler);

  ResponseBody Function(RequestOptions options) onlineHandler;
  bool offline = false;
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    if (offline) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    return onlineHandler(options);
  }

  @override
  void close({bool force = false}) {}
}

class _FakeNetworkStatus implements NetworkStatus {
  bool online = true;
  int onlineMarks = 0;
  int offlineMarks = 0;

  @override
  bool get isOnline => online;

  @override
  Future<void> start() async {}

  @override
  void markOffline() {
    offlineMarks++;
    online = false;
  }

  @override
  void markOnline() {
    onlineMarks++;
    online = true;
  }

  @override
  void dispose() {}
}

class _RefreshingNetworkStatus implements NetworkStatusRefresher {
  bool online = true;
  bool reachableOnRefresh = true;
  int refreshes = 0;

  @override
  bool get isOnline => online;

  @override
  Future<void> start() async {}

  @override
  Future<void> refresh({bool force = false}) async {
    refreshes++;
    await Future<void>.delayed(Duration.zero);
    online = reachableOnRefresh;
  }

  @override
  void markOffline() {
    online = false;
  }

  @override
  void markOnline() {
    online = true;
  }

  @override
  void dispose() {}
}

ResponseBody _json(Object? body, {int status = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

Map<String, dynamic> _success(Object? data) => {
  'status': 'SUCCESS',
  'message': 'ok',
  'data': data,
  'timestamp': '2026-12-17T08:00:00',
};

void main() {
  setUpAll(sqfliteFfiInit);

  late Database db;
  late AppDatabase appDatabase;
  late ResponseCache cache;
  late _SwitchableAdapter adapter;
  late _FakeNetworkStatus networkStatus;
  late Dio dio;

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await AppDatabase.createSchema(db);
    appDatabase = AppDatabase(opener: () async => db);
    cache = ResponseCache(appDatabase);
    networkStatus = _FakeNetworkStatus();
    adapter = _SwitchableAdapter(
      (_) => _json(
        _success([
          {'id': 'leave-1', 'status': 'AP'},
        ]),
      ),
    );
    dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
      ..httpClientAdapter = adapter
      ..interceptors.add(
        OfflineCacheInterceptor(cache, networkStatus: networkStatus),
      );
  });

  tearDown(() => db.close());

  test('caches a GET response and serves it while offline', () async {
    final first = await dio.get<Object?>(
      '/api/leave/my',
      queryParameters: {'month': '11', 'year': '2026'},
    );
    expect((first.data as Map)['status'], 'SUCCESS');
    expect(await cache.count(), 1);

    adapter.offline = true;
    final second = await dio.get<Object?>(
      '/api/leave/my',
      queryParameters: {'month': '11', 'year': '2026'},
    );
    expect((second.data as Map)['status'], 'SUCCESS');
    expect((second.data as Map)['data'], isA<List>());
    expect(adapter.calls, 2);
  });

  test(
    'offline GET is served from cache without calling the adapter',
    () async {
      await dio.get<Object?>('/api/leave/my');
      expect(adapter.calls, 1);

      networkStatus.online = false;
      final cached = await dio.get<Object?>('/api/leave/my');
      expect((cached.data as Map)['status'], 'SUCCESS');
      expect(adapter.calls, 1);
    },
  );

  test('onRequest awaits a status refresh before gating the request', () async {
    final status = _RefreshingNetworkStatus();
    final refreshingDio = Dio(BaseOptions(baseUrl: 'http://api.test'))
      ..httpClientAdapter = adapter
      ..interceptors.add(OfflineCacheInterceptor(cache, networkStatus: status));

    await refreshingDio.get<Object?>('/api/leave/my');
    expect(adapter.calls, 1);
    expect(status.refreshes, 1);

    // The interface/socket state changes only inside the async refresh. If the
    // interceptor did not await it, the request would reach the adapter.
    status.reachableOnRefresh = false;
    final cached = await refreshingDio.get<Object?>('/api/leave/my');
    expect((cached.data as Map)['status'], 'SUCCESS');
    expect(adapter.calls, 1);
    expect(status.refreshes, 2);
    expect(status.online, isFalse);

    await expectLater(
      refreshingDio.post<Object?>('/api/leave', data: {'reason': 'x'}),
      throwsA(isA<DioException>()),
    );
    expect(adapter.calls, 1);
    expect(status.refreshes, 3);
  });

  test('offline GET without cache fails without calling the adapter', () async {
    networkStatus.online = false;
    await expectLater(
      dio.get<Object?>('/api/leave/my'),
      throwsA(
        isA<DioException>().having(
          (error) => error.type,
          'type',
          DioExceptionType.connectionError,
        ),
      ),
    );
    expect(adapter.calls, 0);
  });

  test('offline writes fail without calling the adapter', () async {
    networkStatus.online = false;
    await expectLater(
      dio.post<Object?>('/api/leave', data: {'reason': 'x'}),
      throwsA(isA<DioException>()),
    );
    expect(adapter.calls, 0);
  });

  test('offline file downloads fail without calling the adapter', () async {
    networkStatus.online = false;
    await expectLater(
      dio.get<Object?>('/api/files/document.pdf'),
      throwsA(isA<DioException>()),
    );
    expect(adapter.calls, 0);
  });

  test('a connection failure marks the device offline', () async {
    adapter.offline = true;
    await expectLater(
      dio.get<Object?>('/api/leave/my'),
      throwsA(isA<DioException>()),
    );
    expect(networkStatus.online, isFalse);
  });

  test('a server response marks the device online', () async {
    await dio.get<Object?>('/api/leave/my');
    expect(networkStatus.onlineMarks, 1);
  });

  test('a cached offline response does not mark the device online', () async {
    await dio.get<Object?>('/api/leave/my');
    networkStatus.onlineMarks = 0;

    networkStatus.online = false;
    await dio.get<Object?>('/api/leave/my');
    expect(networkStatus.onlineMarks, 0);
    expect(networkStatus.online, isFalse);
  });

  test('offline GET without a cached response still fails', () async {
    adapter.offline = true;
    await expectLater(
      dio.get<Object?>('/api/leave/my', queryParameters: {'month': '12'}),
      throwsA(
        isA<DioException>().having(
          (error) => error.type,
          'type',
          DioExceptionType.connectionError,
        ),
      ),
    );
  });

  test('a successful write clears cached reads', () async {
    await dio.get<Object?>('/api/leave/my');
    expect(await cache.count(), 1);

    await dio.post<Object?>('/api/leave', data: {'reason': 'x'});
    expect(await cache.count(), 0);

    adapter.offline = true;
    await expectLater(
      dio.get<Object?>('/api/leave/my'),
      throwsA(isA<DioException>()),
    );
  });

  test('writes are never served from the cache while offline', () async {
    adapter.offline = true;
    await expectLater(
      dio.post<Object?>('/api/leave', data: {'reason': 'x'}),
      throwsA(isA<DioException>()),
    );
    expect(await cache.count(), 0);
  });

  test('file downloads are not cached', () async {
    adapter.onlineHandler = (_) => ResponseBody.fromString(
      'pdf-bytes',
      200,
      headers: {
        Headers.contentTypeHeader: ['application/pdf'],
      },
    );
    await dio.get<Object?>('/api/files/document.pdf');
    expect(await cache.count(), 0);
  });

  test('each account has its own cache', () async {
    final dbs = <String, Database>{};
    Future<Database> open(String? accountId) async {
      final key = accountId ?? 'none';
      final opened = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
      );
      await AppDatabase.createSchema(opened);
      dbs[key] = opened;
      return opened;
    }

    final scoped = AppDatabase(accountOpener: open);
    final scopedCache = ResponseCache(scoped);
    await scoped.switchAccount('account-a');
    await scopedCache.write(
      key: 'http://api.test/api/leave/my',
      path: '/api/leave/my',
      data: _success([]),
      statusCode: 200,
    );
    expect(await scopedCache.count(), 1);

    await scoped.switchAccount('account-b');
    expect(await scopedCache.read('http://api.test/api/leave/my'), isNull);
    expect(await scopedCache.count(), 0);

    await scoped.close();
    for (final item in dbs.values) {
      if (item.isOpen) await item.close();
    }
  });
}
