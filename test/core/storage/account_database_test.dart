import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/core/storage/app_database.dart';
import 'package:hr_app/core/storage/storage_keys.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test('account hash, file name and key are deterministic and isolated', () {
    final hashA = AppDatabase.accountHash('user-1001');
    final again = AppDatabase.accountHash('user-1001');
    final hashB = AppDatabase.accountHash('user-2002');

    expect(hashA, again);
    expect(hashA, isNot(hashB));
    expect(hashA, matches(RegExp(r'^[0-9a-f]{16}$')));
    expect(
      AppDatabase.fileNameForAccount('user-1001'),
      isNot(AppDatabase.fileNameForAccount('user-2002')),
    );
    expect(
      StorageKeys.accountDatabaseKey(hashA),
      isNot(StorageKeys.accountDatabaseKey(hashB)),
    );
    expect(AppDatabase.accountHash('  user-1001  '), hashA);
  });

  test('schema includes the response cache, app meta and payslips tables', () async {
    final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    addTearDown(db.close);
    await AppDatabase.createSchema(db);

    final rows = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    );
    final names = {for (final row in rows) row['name'] as String};
    expect(names, contains(AppDatabase.responseCacheTable));
    expect(names, contains(AppDatabase.appMetaTable));
    expect(names, contains(AppDatabase.payslipsTable));
  });

  test('switchAccount closes the old database and opens the new one', () async {
    final opened = <String, Database>{};

    Future<Database> open(String? accountId) async {
      final key = accountId ?? 'none';
      final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
      await AppDatabase.createSchema(db);
      opened[key] = db;
      return db;
    }

    final appDatabase = AppDatabase(accountOpener: open);
    await appDatabase.switchAccount('account-a');
    final dbA = await appDatabase.database;
    await dbA.insert(AppDatabase.opportunitiesTable, {
      'id': 'plg-a',
      'code': 'PLG-A',
      'name': 'Milik A',
      'partner_name': 'Mitra',
      'estimated_revenue': 1000,
      'created_at': 1,
      'status': 'draft',
    });

    await appDatabase.switchAccount('account-b');
    final dbB = await appDatabase.database;
    expect(dbA.isOpen, isFalse);
    expect(dbB.isOpen, isTrue);
    expect(await dbB.query(AppDatabase.opportunitiesTable), isEmpty);

    // Switching back opens a fresh database for A; the closed handle is never
    // reused.
    await appDatabase.switchAccount('account-a');
    final dbA2 = await appDatabase.database;
    expect(identical(dbA, dbA2), isFalse);
    expect(dbB.isOpen, isFalse);
    await appDatabase.close();
    expect(dbA2.isOpen, isFalse);
  });
}
