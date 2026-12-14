import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/core/storage/app_database.dart';
import 'package:hr_app/features/activity/data/datasources/activity_assignee_local_datasource.dart';
import 'package:hr_app/features/activity/data/datasources/activity_remote_datasource.dart';
import 'package:hr_app/features/activity/data/models/activity_dto.dart';
import 'package:hr_app/features/activity/data/repositories/activity_repository_impl.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Remote stub that only implements the assignee directory request.
class _FakeRemote implements ActivityRemoteDataSource {
  _FakeRemote({this.error});

  final Object? error;
  int calls = 0;

  @override
  Future<List<ActivityEmployeeDto>> searchAssignees() async {
    calls++;
    final failure = error;
    if (failure != null) throw failure;
    return const [];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(sqfliteFfiInit);

  late Database db;
  late AppDatabase appDatabase;
  late ActivityAssigneeLocalDataSource cache;

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await AppDatabase.createSchema(db);
    appDatabase = AppDatabase(opener: () async => db);
    cache = ActivityAssigneeLocalDataSource(database: appDatabase);
  });

  tearDown(() async {
    await db.close();
  });

  test('upserts and searches by name, number, username and email', () async {
    await cache.upsertAll(const [
      ActivityEmployeeDto(
        id: 'emp-1',
        employeeNumber: '',
        fullName: 'Budi Santoso',
        username: 'budi',
        email: 'budi@example.com',
      ),
      ActivityEmployeeDto(
        id: 'emp-2',
        employeeNumber: 'EMP-002',
        fullName: 'Sari Wulandari',
        username: 'sari',
        email: 'sari@example.com',
      ),
    ]);

    expect((await cache.search('budi')).map((row) => row.id), ['emp-1']);
    expect((await cache.search('EMP-002')).map((row) => row.id), ['emp-2']);
    expect((await cache.search('sari@example')).map((row) => row.id), [
      'emp-2',
    ]);
    expect(await cache.all(), hasLength(2));
  });

  test('upsert replaces the row for the same ad user id', () async {
    await cache.upsertAll(const [
      ActivityEmployeeDto(
        id: 'emp-1',
        employeeNumber: '',
        fullName: 'Budi Lama',
      ),
    ]);
    await cache.upsertAll(const [
      ActivityEmployeeDto(
        id: 'emp-1',
        employeeNumber: '',
        fullName: 'Budi Baru',
      ),
    ]);

    final rows = await cache.all();
    expect(rows, hasLength(1));
    expect(rows.single.fullName, 'Budi Baru');
  });

  test('clear empties the cache', () async {
    await cache.upsertAll(const [
      ActivityEmployeeDto(id: 'emp-1', employeeNumber: '', fullName: 'Budi'),
    ]);
    await cache.clear();

    expect(await cache.all(), isEmpty);
  });

  test('repository falls back to the cache when the request fails', () async {
    await cache.upsertAll(const [
      ActivityEmployeeDto(
        id: 'emp-1',
        employeeNumber: 'EMP-001',
        fullName: 'Budi Santoso',
      ),
    ]);
    final remote = _FakeRemote(error: StateError('offline'));
    final repository = ActivityRepositoryImpl(
      remote: remote,
      assigneeCache: cache,
    );

    final rows = await repository.searchAssignees('budi');

    expect(rows.single.displayName, 'Budi Santoso');
    expect(remote.calls, 1);
  });

  test(
    'repository rethrows when the request and cache are both empty',
    () async {
      final repository = ActivityRepositoryImpl(
        remote: _FakeRemote(error: StateError('offline')),
        assigneeCache: cache,
      );

      expect(
        () => repository.searchAssignees('budi'),
        throwsA(isA<StateError>()),
      );
    },
  );
}
