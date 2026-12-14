import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/core/storage/app_database.dart';
import 'package:hr_app/features/medical_claim/data/medical_claim_repository.dart';
import 'package:hr_app/features/medical_claim/domain/entities/medical_claim.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Database db;
  late AppDatabase appDatabase;
  late MedicalClaimRepository repository;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await AppDatabase.createSchema(db);
    appDatabase = AppDatabase(opener: () async => db);
    repository = MedicalClaimRepository(database: appDatabase);
  });

  tearDown(() => db.close());

  Future<MedicalClaim> addClaim({String facility = 'Klinik Uji'}) {
    return repository.add(
      type: MedicalClaimType.outpatient,
      facility: facility,
      amount: 450000,
      description: 'Konsultasi dokter umum.',
      employeeName: 'Syelly Nawilna',
      employeePosition: 'Web Design and SEO Spesialis',
      attachmentName: 'bukti.pdf',
    );
  }

  test('starts empty and persists a submitted claim', () async {
    expect(await repository.all(), isEmpty);

    final claim = await addClaim();

    expect(claim.id, 'MC-${DateTime.now().year}-001');
    expect(claim.status, MedicalClaimStatus.pending);
    expect(claim.isOwn, isTrue);

    final rows = await repository.all();
    expect(rows, hasLength(1));
    expect(rows.single.id, claim.id);
    expect(rows.single.facility, 'Klinik Uji');
    expect(rows.single.amount, 450000);
    expect(rows.single.attachmentName, 'bukti.pdf');
  });

  test('numbers claims sequentially within the year', () async {
    final first = await addClaim();
    final second = await addClaim(facility: 'Klinik Kedua');

    expect(first.id, endsWith('-001'));
    expect(second.id, endsWith('-002'));
    expect(await repository.all(), hasLength(2));
  });

  test('decide records the status and HR note', () async {
    final claim = await addClaim();

    await repository.decide(
      claim.id,
      approve: true,
      note: 'Disetujui sesuai kebijakan.',
    );

    final row = (await repository.all()).single;
    expect(row.status, MedicalClaimStatus.approved);
    expect(row.hrNote, 'Disetujui sesuai kebijakan.');
  });

  test('logout cache clear keeps medical claims but drops assignees', () async {
    await addClaim();
    await db.insert(AppDatabase.assigneesTable, {
      'ad_user_id': 'emp-1',
      'full_name': 'Budi Santoso',
      'employee_number': 'EMP-001',
      'username': 'budi',
      'email': 'budi@example.com',
      'cached_at': DateTime.now().millisecondsSinceEpoch,
    });

    await appDatabase.clearAll();

    expect(await repository.all(), hasLength(1));
    expect(await db.query(AppDatabase.assigneesTable), isEmpty);
  });
}
