import 'dart:convert';

import 'package:sqflite_sqlcipher/sqflite.dart';

import 'app_database.dart';

/// One cached HTTP response read back from SQLite.
class CachedResponse {
  const CachedResponse({
    required this.data,
    required this.statusCode,
    required this.fetchedAt,
  });

  final Object? data;
  final int statusCode;
  final DateTime fetchedAt;
}

/// SQLite-backed cache of successful GET responses.
///
/// Every account's database has its own `response_cache` table, so the cache is
/// encrypted and isolated per account for free. Failures are swallowed: a
/// broken cache must never break networking.
class ResponseCache {
  ResponseCache(this._database);

  final AppDatabase _database;

  Future<CachedResponse?> read(String key) async {
    try {
      final db = await _database.database;
      final rows = await db.query(
        AppDatabase.responseCacheTable,
        where: 'cache_key = ?',
        whereArgs: [key],
        limit: 1,
      );
      if (rows.isEmpty) return null;
      final payload = rows.first['payload'] as String?;
      if (payload == null) return null;
      final status = rows.first['status_code'] as int? ?? 200;
      final fetchedAt = rows.first['fetched_at'] as int? ?? 0;
      return CachedResponse(
        data: jsonDecode(payload),
        statusCode: status,
        fetchedAt: DateTime.fromMillisecondsSinceEpoch(fetchedAt),
      );
    } on Object {
      return null;
    }
  }

  Future<void> write({
    required String key,
    required String path,
    required Object? data,
    required int statusCode,
  }) async {
    try {
      final db = await _database.database;
      await db.insert(AppDatabase.responseCacheTable, {
        'cache_key': key,
        'path': path,
        'payload': jsonEncode(data),
        'status_code': statusCode,
        'fetched_at': DateTime.now().millisecondsSinceEpoch,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    } on Object {
      // Best effort.
    }
  }

  /// Drops every cached response. Called after a successful write so the next
  /// read reflects the server's new state.
  Future<void> clear() async {
    try {
      final db = await _database.database;
      await db.delete(AppDatabase.responseCacheTable);
    } on Object {
      // Best effort.
    }
  }

  Future<int> count() async {
    try {
      final db = await _database.database;
      final rows = await db.rawQuery(
        'SELECT COUNT(*) AS total FROM ${AppDatabase.responseCacheTable}',
      );
      return (rows.first['total'] as int?) ?? 0;
    } on Object {
      return 0;
    }
  }
}
