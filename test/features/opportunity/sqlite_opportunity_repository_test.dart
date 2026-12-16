import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/core/storage/app_database.dart';
import 'package:hr_app/features/opportunity/data/repositories/sqlite_opportunity_repository.dart';
import 'package:hr_app/features/opportunity/domain/entities/contact.dart';
import 'package:hr_app/features/opportunity/domain/entities/opportunity.dart';
import 'package:hr_app/features/opportunity/domain/entities/opportunity_task.dart';
import 'package:hr_app/features/opportunity/domain/entities/partner.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Database db;
  late AppDatabase appDatabase;
  late SqliteOpportunityRepository repository;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await AppDatabase.createSchema(db);
    appDatabase = AppDatabase(opener: () async => db);
    repository = SqliteOpportunityRepository(database: appDatabase);
  });

  tearDown(() => db.close());

  Opportunity newOpportunity({
    String id = 'plg-0013',
    String code = 'PLG-0013',
  }) {
    return Opportunity(
      id: id,
      code: code,
      name: 'Instalasi jaringan kantor',
      partnerName: 'PT Sinar Abadi',
      estimatedRevenue: 45000000,
      createdAt: DateTime(2026, 12, 10),
      status: OpportunityStatus.inProgress,
      documentNumber: '000029347',
      organization: 'Batavia',
      currency: 'IDR',
      targetDate: DateTime(2027, 1, 20),
      contactName: 'Andi Wijaya',
      partnerCategory: 'Pelanggan korporat',
      owner: 'Raka Pratama',
      coOwner: 'Dina Maharani',
      notes: 'Catatan peluang.',
    );
  }

  OpportunityTask newTask({
    String id = 'tsk-new',
    String opportunityId = 'plg-0011',
    DateTime? createdAt,
  }) {
    return OpportunityTask(
      id: id,
      documentNumber: '000029350',
      organization: 'Batavia',
      title: 'Kirim penawaran final',
      type: OpportunityTaskType.phone,
      status: OpportunityTaskStatus.planned,
      startDate: DateTime(2026, 12, 10),
      dueDate: DateTime(2026, 12, 12),
      startTime: '11:00',
      reminder: '30 menit',
      duration: '45 menit',
      assignee: 'Syelly Nawlina',
      pic: 'Nadia Putri',
      opportunityId: opportunityId,
      description: 'Kirim ke Nadia.',
      createdAt: createdAt ?? DateTime(2026, 12, 10, 8),
    );
  }

  test('seeds fixtures once and computes the next numbers', () async {
    final history = await repository.history();
    expect(history, hasLength(6));
    expect(history.first.id, 'plg-0012');
    expect(history.last.id, 'plg-0007');
    expect(history.first.estimatedRevenue, 45000000);

    final tasks = await repository.tasksFor('plg-0011');
    expect(tasks, hasLength(3));
    expect(tasks.first.id, 'tsk-0001');
    expect(tasks.first.type, OpportunityTaskType.phone);
    expect(tasks.first.status, OpportunityTaskStatus.planned);
    expect(tasks.first.startDate, DateTime(2026, 12, 7));
    expect(tasks.first.dueDate, DateTime(2026, 12, 9));
    expect(tasks.first.createdAt, DateTime(2026, 12, 7, 9, 41));

    expect(await repository.partners(), hasLength(4));
    expect(await repository.contacts(), hasLength(4));
    expect((await repository.partners()).first.name, 'PT Sinar Abadi');
    expect((await repository.contacts()).first.name, 'Andi Wijaya');

    expect(await repository.nextDocumentNumber(), '000029347');
    expect(await repository.nextTaskDocumentNumber(), '000029350');
    expect(await repository.nextCode(), 'PLG-0013');

    // A fresh repository on the same database must not duplicate the seed.
    final reopened = SqliteOpportunityRepository(database: appDatabase);
    expect(await reopened.history(), hasLength(6));
    expect(await reopened.tasksFor('plg-0011'), hasLength(3));
    expect(await reopened.partners(), hasLength(4));
  });

  test(
    'persists a created opportunity across repository instances and logout',
    () async {
      final opportunity = newOpportunity();
      await repository.saveOpportunity(opportunity);

      expect(await repository.history(), hasLength(7));
      expect(await repository.nextCode(), 'PLG-0014');
      expect(await repository.nextDocumentNumber(), '000029348');

      final reopened = SqliteOpportunityRepository(database: appDatabase);
      final stored = await reopened.detail('plg-0013');
      expect(stored, isNotNull);
      expect(stored!.name, opportunity.name);
      expect(stored.partnerName, 'PT Sinar Abadi');
      expect(stored.estimatedRevenue, 45000000);
      expect(stored.createdAt, DateTime(2026, 12, 10));
      expect(stored.status, OpportunityStatus.inProgress);
      expect(stored.documentNumber, '000029347');
      expect(stored.organization, 'Batavia');
      expect(stored.currency, 'IDR');
      expect(stored.targetDate, DateTime(2027, 1, 20));
      expect(stored.contactName, 'Andi Wijaya');
      expect(stored.partnerCategory, 'Pelanggan korporat');
      expect(stored.owner, 'Raka Pratama');
      expect(stored.coOwner, 'Dina Maharani');
      expect(stored.notes, 'Catatan peluang.');

      await appDatabase.clearAll();
      final afterLogout = SqliteOpportunityRepository(database: appDatabase);
      expect((await afterLogout.history()), hasLength(7));
      expect(await afterLogout.detail('plg-0013'), isNotNull);
    },
  );

  test('updates an opportunity in place', () async {
    final existing = (await repository.detail('plg-0011'))!;
    await repository.updateOpportunity(
      Opportunity(
        id: existing.id,
        code: existing.code,
        name: 'Kursi ruang rapat baru',
        partnerName: existing.partnerName,
        estimatedRevenue: 20000000,
        createdAt: existing.createdAt,
        status: OpportunityStatus.won,
        documentNumber: existing.documentNumber,
        organization: existing.organization,
        currency: existing.currency,
        targetDate: existing.targetDate,
        contactName: existing.contactName,
        partnerCategory: existing.partnerCategory,
        owner: existing.owner,
        coOwner: existing.coOwner,
        notes: 'Catatan diperbarui.',
      ),
    );

    final updated = (await repository.detail('plg-0011'))!;
    expect(updated.name, 'Kursi ruang rapat baru');
    expect(updated.estimatedRevenue, 20000000);
    expect(updated.status, OpportunityStatus.won);
    expect(updated.notes, 'Catatan diperbarui.');
    expect(await repository.history(), hasLength(6));
    // Tasks are untouched by an opportunity edit.
    expect(await repository.tasksFor('plg-0011'), hasLength(3));
  });

  test('deletes an opportunity together with its tasks', () async {
    await repository.deleteOpportunity('plg-0011');

    expect(await repository.detail('plg-0011'), isNull);
    expect(await repository.tasksFor('plg-0011'), isEmpty);
    expect(await repository.history(), hasLength(5));
    expect(await repository.tasksFor('plg-0012'), isEmpty);

    // A fresh repository must not re-seed the deleted fixtures.
    final reopened = SqliteOpportunityRepository(database: appDatabase);
    expect(await reopened.detail('plg-0011'), isNull);
    expect(await reopened.history(), hasLength(5));
  });

  test(
    're-seeding does not happen after every opportunity is deleted',
    () async {
      for (final item in await repository.history()) {
        await repository.deleteOpportunity(item.id);
      }

      final reopened = SqliteOpportunityRepository(database: appDatabase);
      expect(await reopened.history(), isEmpty);
      expect(await reopened.partners(), hasLength(4));
    },
  );

  test('saves, updates and deletes tasks with SQLite persistence', () async {
    final task = newTask();
    await repository.saveTask(task);

    var tasks = await repository.tasksFor('plg-0011');
    expect(tasks, hasLength(4));
    expect(tasks.first.id, 'tsk-new');
    expect(tasks.first.title, 'Kirim penawaran final');
    expect(await repository.nextTaskDocumentNumber(), '000029351');

    final reopened = SqliteOpportunityRepository(database: appDatabase);
    final stored = (await reopened.tasksFor('plg-0011')).first;
    expect(stored.type, OpportunityTaskType.phone);
    expect(stored.status, OpportunityTaskStatus.planned);
    expect(stored.startDate, DateTime(2026, 12, 10));
    expect(stored.dueDate, DateTime(2026, 12, 12));
    expect(stored.startTime, '11:00');
    expect(stored.reminder, '30 menit');
    expect(stored.duration, '45 menit');
    expect(stored.assignee, 'Syelly Nawlina');
    expect(stored.pic, 'Nadia Putri');
    expect(stored.organization, 'Batavia');
    expect(stored.description, 'Kirim ke Nadia.');
    expect(stored.createdAt, DateTime(2026, 12, 10, 8));

    await repository.updateTask(
      stored.copyWith(
        title: 'Kirim penawaran revisi',
        status: OpportunityTaskStatus.completed,
        type: OpportunityTaskType.task,
      ),
    );
    tasks = await repository.tasksFor('plg-0011');
    expect(tasks, hasLength(4));
    expect(tasks.first.title, 'Kirim penawaran revisi');
    expect(tasks.first.status, OpportunityTaskStatus.completed);
    expect(tasks.first.type, OpportunityTaskType.task);

    await repository.deleteTask('tsk-new');
    expect(await repository.tasksFor('plg-0011'), hasLength(3));
  });

  test('persists partners and contacts', () async {
    await repository.savePartner(
      const Partner(
        id: 'ptr-9',
        name: 'PT Karya Baru',
        code: 'MIT-0190',
        category: 'Supplier',
        taxNumber: '01.234.567.8-901.000',
        phone: '021-5550190',
        email: 'hello@karyabaru.id',
        address: 'Jl. Uji No. 9, Jakarta',
      ),
    );
    await repository.saveContact(
      const Contact(
        id: 'ctc-9',
        name: 'Dewi Anggraini',
        partnerName: 'PT Karya Baru',
        position: 'Staf Pengadaan',
        phone: '0812-0000-0000',
        email: 'dewi@karyabaru.id',
      ),
    );

    final reopened = SqliteOpportunityRepository(database: appDatabase);
    final partner = (await reopened.partners()).last;
    expect(partner.id, 'ptr-9');
    expect(partner.name, 'PT Karya Baru');
    expect(partner.code, 'MIT-0190');
    expect(partner.category, 'Supplier');
    expect(partner.taxNumber, '01.234.567.8-901.000');
    expect(partner.phone, '021-5550190');
    expect(partner.email, 'hello@karyabaru.id');
    expect(partner.address, 'Jl. Uji No. 9, Jakarta');

    final contact = (await reopened.contacts()).last;
    expect(contact.id, 'ctc-9');
    expect(contact.name, 'Dewi Anggraini');
    expect(contact.partnerName, 'PT Karya Baru');
    expect(contact.position, 'Staf Pengadaan');
    expect(contact.phone, '0812-0000-0000');
    expect(contact.email, 'dewi@karyabaru.id');
  });
}
