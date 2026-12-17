import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/core/storage/app_database.dart';
import 'package:hr_app/features/payroll/data/payslip_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  late Database db;
  late AppDatabase appDatabase;
  late PayslipRepository repository;

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await AppDatabase.createSchema(db);
    appDatabase = AppDatabase(opener: () async => db);
    repository = PayslipRepository(database: appDatabase);
  });

  tearDown(() => db.close());

  test('seeds payslips once and reads them from SQLite', () async {
    final rows = await repository.all();
    expect(rows, hasLength(1));
    expect(rows.first.id, 'SLP-2026-10-2601002');
    expect(rows.first.netAmount, 7850000);
    expect(rows.first.sections.first.lines.first.label, 'Gaji Pokok');

    final found = await repository.findById('SLP-2026-10-2601002');
    expect(found, isNotNull);
    expect(found!.sections, hasLength(2));
    expect(await repository.findById('missing'), isNull);

    // A fresh repository on the same database must not duplicate the seed.
    final reopened = PayslipRepository(database: appDatabase);
    expect(await reopened.all(), hasLength(1));
  });

  test('save upserts a payslip in the account database', () async {
    final existing = (await repository.findById('SLP-2026-10-2601002'))!;
    await repository.save(
      PayslipRepository.fromJson(
        <String, dynamic>{
          ...PayslipRepository.toJson(existing),
          'netAmount': 9000000,
        },
      ),
    );
    expect((await repository.findById(existing.id))!.netAmount, 9000000);
  });
}
