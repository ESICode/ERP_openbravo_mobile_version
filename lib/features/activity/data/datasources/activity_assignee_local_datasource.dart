import 'package:sqflite_sqlcipher/sqflite.dart';

import '../../../../core/storage/app_database.dart';
import '../models/activity_dto.dart';

/// SQLite cache for the activity assignee directory.
///
/// The directory is small (active employees), so the whole list is stored and
/// searched locally. Every method may throw; the repository treats the cache
/// as best-effort and falls back to the network.
class ActivityAssigneeLocalDataSource {
  ActivityAssigneeLocalDataSource({required AppDatabase database})
    : _database = database;

  final AppDatabase _database;

  Future<void> upsertAll(List<ActivityEmployeeDto> rows) async {
    if (rows.isEmpty) return;
    final db = await _database.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final batch = db.batch();
    for (final row in rows) {
      if (row.id.isEmpty) continue;
      batch.insert(AppDatabase.assigneesTable, {
        'ad_user_id': row.id,
        'full_name': row.fullName,
        'employee_number': row.employeeNumber,
        'username': row.username,
        'email': row.email,
        'cached_at': now,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  Future<List<ActivityEmployeeDto>> all({int limit = 1000}) async {
    final db = await _database.database;
    final rows = await db.query(
      AppDatabase.assigneesTable,
      orderBy: 'full_name COLLATE NOCASE',
      limit: limit,
    );
    return rows.map(ActivityEmployeeDto.fromCache).toList(growable: false);
  }

  Future<List<ActivityEmployeeDto>> search(
    String query, {
    int limit = 20,
  }) async {
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) return const [];
    final db = await _database.database;
    final rows = await db.query(
      AppDatabase.assigneesTable,
      where:
          'instr(lower(full_name), ?) > 0 '
          'OR instr(lower(employee_number), ?) > 0 '
          'OR instr(lower(username), ?) > 0 '
          'OR instr(lower(email), ?) > 0',
      whereArgs: [needle, needle, needle, needle],
      orderBy: 'full_name COLLATE NOCASE',
      limit: limit,
    );
    return rows.map(ActivityEmployeeDto.fromCache).toList(growable: false);
  }

  Future<void> clear() async {
    final db = await _database.database;
    await db.delete(AppDatabase.assigneesTable);
  }
}
