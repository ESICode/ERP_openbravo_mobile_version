import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/core/network/interceptors/offline_cache_interceptor.dart';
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
  late Dio dio;

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await AppDatabase.createSchema(db);
    appDatabase = AppDatabase(opener: () async => db);
    cache = ResponseCache(appDatabase);
    adapter = _SwitchableAdapter(
      (_) => _json(
        _success([
          {'id': 'leave-1', 'status': 'AP'},
        ]),
      ),
    );
    dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
      ..httpClientAdapter = adapter
      ..interceptors.add(OfflineCacheInterceptor(cache));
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
      final opened = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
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
