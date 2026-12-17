import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/core/lifecycle/session_reset.dart';
import 'package:hr_app/core/storage/app_database.dart';
import 'package:hr_app/core/storage/key_value_store.dart';
import 'package:hr_app/core/storage/secure_store.dart';
import 'package:hr_app/core/storage/storage_keys.dart';
import 'package:hr_app/features/medical_claim/data/medical_claim_repository.dart';
import 'package:hr_app/features/medical_claim/domain/entities/medical_claim.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FakeSecureStore extends SecureStore {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }

  @override
  Future<void> deleteAll() async {
    throw StateError('logout must not clear the database key');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('logout keeps the database key and medical claims', () async {
    sqfliteFfiInit();
    final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await AppDatabase.createSchema(db);
    addTearDown(db.close);

    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final keyValueStore = KeyValueStore();
    await keyValueStore.setString(StorageKeys.sessionUsername, 'syelly');

    final secureStore = _FakeSecureStore()
      ..values[StorageKeys.secureUsername] = 'syelly'
      ..values[StorageKeys.securePassword] = 'secret'
      ..values[StorageKeys.secureToken] = 'token'
      ..values[StorageKeys.databaseKey] = 'db-key';

    final appDatabase = AppDatabase(opener: () async => db);
    final repository = MedicalClaimRepository(database: appDatabase);
    await repository.add(
      type: MedicalClaimType.outpatient,
      facility: 'Klinik Uji',
      amount: 450000,
      description: 'Konsultasi dokter umum.',
      employeeName: 'Syelly Nawilna',
      employeePosition: 'Web Design and SEO Spesialis',
    );

    final reset = SessionReset(
      secureStore: secureStore,
      keyValueStore: keyValueStore,
      database: appDatabase,
    );
    await reset.run();

    expect(secureStore.values[StorageKeys.databaseKey], 'db-key');
    expect(secureStore.values.containsKey(StorageKeys.secureUsername), isFalse);
    expect(secureStore.values.containsKey(StorageKeys.securePassword), isFalse);
    expect(secureStore.values.containsKey(StorageKeys.secureToken), isFalse);
    expect(await keyValueStore.getString(StorageKeys.sessionUsername), isNull);
    expect(await repository.all(), hasLength(1));
  });

  test(
    'logout with deleteLocalData removes the account key and closes the db',
    () async {
      sqfliteFfiInit();
      final opened = <String, Database>{};
      Future<Database> open(String? accountId) async {
        final key = accountId ?? 'none';
        final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
        await AppDatabase.createSchema(db);
        opened[key] = db;
        return db;
      }

      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final keyValueStore = KeyValueStore();

      const accountId = 'user-1001';
      final hash = AppDatabase.accountHash(accountId);
      final accountKeyName = StorageKeys.accountDatabaseKey(hash);
      final secureStore = _FakeSecureStore()
        ..values[accountKeyName] = 'account-key'
        ..values[StorageKeys.secureUsername] = 'syelly';

      final appDatabase = AppDatabase(
        accountOpener: open,
        secureStore: secureStore,
      );
      await appDatabase.switchAccount(accountId);
      final db = await appDatabase.database;
      expect(secureStore.values[accountKeyName], 'account-key');

      final reset = SessionReset(
        secureStore: secureStore,
        keyValueStore: keyValueStore,
        database: appDatabase,
      );
      await reset.run(deleteLocalData: true);

      expect(secureStore.values.containsKey(accountKeyName), isFalse);
      expect(db.isOpen, isFalse);
    },
  );
}
