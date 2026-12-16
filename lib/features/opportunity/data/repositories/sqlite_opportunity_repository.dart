import 'package:sqflite_sqlcipher/sqflite.dart';

import '../../../../core/storage/app_database.dart';
import '../../domain/entities/contact.dart';
import '../../domain/entities/opportunity.dart';
import '../../domain/entities/opportunity_task.dart';
import '../../domain/entities/partner.dart';
import '../../domain/repositories/opportunity_repository.dart';
import '../opportunity_fixtures.dart';

/// Encrypted on-device storage for opportunities, tasks, partners and contacts.
///
/// The rows live in [AppDatabase] (SQLCipher), so they survive app restarts and
/// logout. Fixtures are inserted once on first use and a meta flag prevents
/// them from coming back after the user edits or deletes them.
class SqliteOpportunityRepository implements OpportunityRepository {
  SqliteOpportunityRepository({required AppDatabase database})
    : _database = database;

  final AppDatabase _database;

  static const int _documentBase = 29341;
  static const String _seedKey = 'seeded';

  Future<void>? _seeding;

  Future<Database> _db() async {
    final db = await _database.database;
    await _ensureSeeded(db);
    return db;
  }

  Future<void> _ensureSeeded(Database db) async {
    final pending = _seeding ??= _seedOnce(db);
    try {
      await pending;
    } on Object {
      if (identical(_seeding, pending)) _seeding = null;
      rethrow;
    }
  }

  Future<void> _seedOnce(Database db) async {
    await db.transaction((txn) async {
      final flag = await txn.query(
        AppDatabase.opportunityMetaTable,
        columns: ['value'],
        where: 'key = ?',
        whereArgs: [_seedKey],
        limit: 1,
      );
      if (flag.isNotEmpty) return;

      for (final partner in OpportunityFixtures.partners) {
        await txn.insert(
          AppDatabase.opportunityPartnersTable,
          _partnerRow(partner),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
      for (final contact in OpportunityFixtures.contacts) {
        await txn.insert(
          AppDatabase.opportunityContactsTable,
          _contactRow(contact),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
      for (final opportunity in OpportunityFixtures.opportunities) {
        await txn.insert(
          AppDatabase.opportunitiesTable,
          _opportunityRow(opportunity),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
      for (final task in OpportunityFixtures.tasks) {
        await txn.insert(
          AppDatabase.opportunityTasksTable,
          _taskRow(task),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
      await txn.insert(AppDatabase.opportunityMetaTable, {
        'key': _seedKey,
        'value': '1',
      });
    });
  }

  @override
  Future<List<Opportunity>> history() async {
    final db = await _db();
    final rows = await db.query(
      AppDatabase.opportunitiesTable,
      orderBy: 'created_at DESC',
    );
    return List.unmodifiable(rows.map(_opportunityFromRow));
  }

  @override
  Future<Opportunity?> detail(String id) async {
    final db = await _db();
    final rows = await db.query(
      AppDatabase.opportunitiesTable,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _opportunityFromRow(rows.first);
  }

  @override
  Future<List<Partner>> partners() async {
    final db = await _db();
    final rows = await db.query(
      AppDatabase.opportunityPartnersTable,
      orderBy: 'rowid ASC',
    );
    return List.unmodifiable(rows.map(_partnerFromRow));
  }

  @override
  Future<List<Contact>> contacts() async {
    final db = await _db();
    final rows = await db.query(
      AppDatabase.opportunityContactsTable,
      orderBy: 'rowid ASC',
    );
    return List.unmodifiable(rows.map(_contactFromRow));
  }

  @override
  Future<List<OpportunityTask>> tasksFor(String opportunityId) async {
    final db = await _db();
    final rows = await db.query(
      AppDatabase.opportunityTasksTable,
      where: 'opportunity_id = ?',
      whereArgs: [opportunityId],
      orderBy: 'created_at DESC',
    );
    return List.unmodifiable(rows.map(_taskFromRow));
  }

  @override
  Future<void> saveOpportunity(Opportunity opportunity) async {
    final db = await _db();
    await db.insert(
      AppDatabase.opportunitiesTable,
      _opportunityRow(opportunity),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> updateOpportunity(Opportunity opportunity) async {
    final db = await _db();
    await db.insert(
      AppDatabase.opportunitiesTable,
      _opportunityRow(opportunity),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteOpportunity(String opportunityId) async {
    final db = await _db();
    await db.transaction((txn) async {
      await txn.delete(
        AppDatabase.opportunityTasksTable,
        where: 'opportunity_id = ?',
        whereArgs: [opportunityId],
      );
      await txn.delete(
        AppDatabase.opportunitiesTable,
        where: 'id = ?',
        whereArgs: [opportunityId],
      );
    });
  }

  @override
  Future<void> savePartner(Partner partner) async {
    final db = await _db();
    await db.insert(
      AppDatabase.opportunityPartnersTable,
      _partnerRow(partner),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> saveContact(Contact contact) async {
    final db = await _db();
    await db.insert(
      AppDatabase.opportunityContactsTable,
      _contactRow(contact),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> saveTask(OpportunityTask task) async {
    final db = await _db();
    await db.insert(
      AppDatabase.opportunityTasksTable,
      _taskRow(task),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> updateTask(OpportunityTask task) async {
    final db = await _db();
    await db.insert(
      AppDatabase.opportunityTasksTable,
      _taskRow(task),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteTask(String taskId) async {
    final db = await _db();
    await db.delete(
      AppDatabase.opportunityTasksTable,
      where: 'id = ?',
      whereArgs: [taskId],
    );
  }

  @override
  Future<String> nextDocumentNumber() async {
    final db = await _db();
    final count =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM ${AppDatabase.opportunitiesTable}',
          ),
        ) ??
        0;
    return (_documentBase + count).toString().padLeft(9, '0');
  }

  @override
  Future<String> nextTaskDocumentNumber() async {
    final db = await _db();
    final rows = await db.query(
      AppDatabase.opportunityTasksTable,
      columns: ['document_number'],
    );
    var highest = _documentBase;
    for (final row in rows) {
      final digits = int.tryParse('${row['document_number'] ?? ''}');
      if (digits != null && digits > highest) highest = digits;
    }
    return (highest + 1).toString().padLeft(9, '0');
  }

  @override
  Future<String> nextCode() async {
    final db = await _db();
    final rows = await db.query(
      AppDatabase.opportunitiesTable,
      columns: ['code'],
    );
    var highest = 0;
    for (final row in rows) {
      final code = '${row['code'] ?? ''}';
      final digits = int.tryParse(code.split('-').last);
      if (digits != null && digits > highest) highest = digits;
    }
    return 'PLG-${(highest + 1).toString().padLeft(4, '0')}';
  }

  static Map<String, Object?> _opportunityRow(Opportunity item) => {
    'id': item.id,
    'code': item.code,
    'name': item.name,
    'partner_name': item.partnerName,
    'estimated_revenue': item.estimatedRevenue,
    'created_at': item.createdAt.millisecondsSinceEpoch,
    'status': item.status.name,
    'document_number': item.documentNumber,
    'organization': item.organization,
    'currency': item.currency,
    'target_date': item.targetDate?.millisecondsSinceEpoch,
    'contact_name': item.contactName,
    'partner_category': item.partnerCategory,
    'owner': item.owner,
    'co_owner': item.coOwner,
    'notes': item.notes,
  };

  static Opportunity _opportunityFromRow(Map<String, Object?> row) {
    return Opportunity(
      id: '${row['id']}',
      code: '${row['code']}',
      name: '${row['name']}',
      partnerName: '${row['partner_name']}',
      estimatedRevenue: (row['estimated_revenue'] as num?)?.toInt() ?? 0,
      createdAt:
          _date(row['created_at']) ?? DateTime.fromMillisecondsSinceEpoch(0),
      status: _enumByName(
        OpportunityStatus.values,
        '${row['status']}',
        OpportunityStatus.draft,
      ),
      documentNumber: '${row['document_number'] ?? ''}',
      organization: '${row['organization'] ?? ''}',
      currency: '${row['currency'] ?? 'IDR'}',
      targetDate: row['target_date'] == null ? null : _date(row['target_date']),
      contactName: '${row['contact_name'] ?? ''}',
      partnerCategory: '${row['partner_category'] ?? ''}',
      owner: '${row['owner'] ?? ''}',
      coOwner: '${row['co_owner'] ?? ''}',
      notes: '${row['notes'] ?? ''}',
    );
  }

  static Map<String, Object?> _taskRow(OpportunityTask item) => {
    'id': item.id,
    'document_number': item.documentNumber,
    'organization': item.organization,
    'title': item.title,
    'type': item.type.name,
    'status': item.status.name,
    'start_date': item.startDate.millisecondsSinceEpoch,
    'due_date': item.dueDate.millisecondsSinceEpoch,
    'start_time': item.startTime,
    'reminder': item.reminder,
    'duration': item.duration,
    'assignee': item.assignee,
    'pic': item.pic,
    'opportunity_id': item.opportunityId,
    'description': item.description,
    'created_at': item.createdAt.millisecondsSinceEpoch,
  };

  static OpportunityTask _taskFromRow(Map<String, Object?> row) {
    final epoch = DateTime.fromMillisecondsSinceEpoch(0);
    return OpportunityTask(
      id: '${row['id']}',
      documentNumber: '${row['document_number'] ?? ''}',
      organization: '${row['organization'] ?? ''}',
      title: '${row['title']}',
      type: _enumByName(
        OpportunityTaskType.values,
        '${row['type']}',
        OpportunityTaskType.task,
      ),
      status: _enumByName(
        OpportunityTaskStatus.values,
        '${row['status']}',
        OpportunityTaskStatus.planned,
      ),
      startDate: _date(row['start_date']) ?? epoch,
      dueDate: _date(row['due_date']) ?? epoch,
      startTime: '${row['start_time'] ?? ''}',
      reminder: '${row['reminder'] ?? ''}',
      duration: '${row['duration'] ?? ''}',
      assignee: '${row['assignee'] ?? ''}',
      pic: '${row['pic'] ?? ''}',
      opportunityId: '${row['opportunity_id']}',
      description: '${row['description'] ?? ''}',
      createdAt: _date(row['created_at']) ?? epoch,
    );
  }

  static Map<String, Object?> _partnerRow(Partner item) => {
    'id': item.id,
    'name': item.name,
    'code': item.code,
    'category': item.category,
    'tax_number': item.taxNumber,
    'phone': item.phone,
    'email': item.email,
    'address': item.address,
  };

  static Partner _partnerFromRow(Map<String, Object?> row) {
    return Partner(
      id: '${row['id']}',
      name: '${row['name']}',
      code: '${row['code'] ?? ''}',
      category: '${row['category'] ?? ''}',
      taxNumber: '${row['tax_number'] ?? ''}',
      phone: '${row['phone'] ?? ''}',
      email: '${row['email'] ?? ''}',
      address: '${row['address'] ?? ''}',
    );
  }

  static Map<String, Object?> _contactRow(Contact item) => {
    'id': item.id,
    'name': item.name,
    'partner_name': item.partnerName,
    'position': item.position,
    'phone': item.phone,
    'email': item.email,
  };

  static Contact _contactFromRow(Map<String, Object?> row) {
    return Contact(
      id: '${row['id']}',
      name: '${row['name']}',
      partnerName: '${row['partner_name'] ?? ''}',
      position: '${row['position'] ?? ''}',
      phone: '${row['phone'] ?? ''}',
      email: '${row['email'] ?? ''}',
    );
  }

  static DateTime? _date(Object? value) {
    if (value is! num) return null;
    return DateTime.fromMillisecondsSinceEpoch(value.toInt());
  }

  static T _enumByName<T extends Enum>(
    List<T> values,
    String name,
    T fallback,
  ) {
    for (final value in values) {
      if (value.name == name) return value;
    }
    return fallback;
  }
}
