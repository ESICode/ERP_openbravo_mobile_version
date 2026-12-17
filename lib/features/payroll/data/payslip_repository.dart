import 'dart:convert';

import 'package:sqflite_sqlcipher/sqflite.dart';

import '../../../core/storage/app_database.dart';
import '../domain/entities/payslip.dart';
import 'payslip_fixtures.dart';

/// Encrypted local storage for salary slips.
///
/// There is no payroll endpoint yet, so the account's SQLite file is the source
/// of truth. Fixtures are seeded once per account and the pages read from this
/// repository instead of the hardcoded list, so swapping in a server sync later
/// only changes how rows are written.
class PayslipRepository {
  PayslipRepository({required AppDatabase database}) : _database = database;

  final AppDatabase _database;

  static const String _seedKey = 'payslips_seeded';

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
        AppDatabase.appMetaTable,
        columns: ['value'],
        where: 'key = ?',
        whereArgs: [_seedKey],
        limit: 1,
      );
      if (flag.isNotEmpty) return;

      final now = DateTime.now().millisecondsSinceEpoch;
      for (final payslip in PayslipFixtures.payslips) {
        await txn.insert(AppDatabase.payslipsTable, {
          'id': payslip.id,
          'payload': jsonEncode(toJson(payslip)),
          'issued_at': payslip.issuedAt.millisecondsSinceEpoch,
          'stored_at': now,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
      await txn.insert(AppDatabase.appMetaTable, {
        'key': _seedKey,
        'value': '1',
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }

  /// Payslips newest first.
  Future<List<Payslip>> all() async {
    final db = await _db();
    final rows = await db.query(
      AppDatabase.payslipsTable,
      orderBy: 'issued_at DESC',
    );
    final result = <Payslip>[];
    for (final row in rows) {
      final payslip = _decode(row['payload'] as String?);
      if (payslip != null) result.add(payslip);
    }
    return result;
  }

  Future<Payslip?> findById(String id) async {
    final db = await _db();
    final rows = await db.query(
      AppDatabase.payslipsTable,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _decode(rows.first['payload'] as String?);
  }

  /// Inserts or replaces one payslip. Used when a payroll endpoint arrives.
  Future<void> save(Payslip payslip) async {
    final db = await _db();
    await db.insert(AppDatabase.payslipsTable, {
      'id': payslip.id,
      'payload': jsonEncode(toJson(payslip)),
      'issued_at': payslip.issuedAt.millisecondsSinceEpoch,
      'stored_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Payslip? _decode(String? payload) {
    if (payload == null || payload.isEmpty) return null;
    try {
      final json = jsonDecode(payload);
      if (json is! Map) return null;
      return fromJson(json.cast<String, dynamic>());
    } on Object {
      return null;
    }
  }

  static Map<String, Object?> toJson(Payslip payslip) => {
    'id': payslip.id,
    'issuedAt': payslip.issuedAt.millisecondsSinceEpoch,
    'netAmount': payslip.netAmount,
    'status': payslip.status.name,
    'employeeName': payslip.employeeName,
    'sections': [
      for (final section in payslip.sections)
        {
          'title': section.title,
          'total': section.total,
          'lines': [
            for (final line in section.lines)
              {
                'label': line.label,
                'amount': line.amount,
                'indent': line.indent,
                'isHeading': line.isHeading,
              },
          ],
        },
    ],
  };

  static Payslip fromJson(Map<String, dynamic> json) {
    final sections = <PayslipSection>[];
    final rawSections = json['sections'];
    if (rawSections is List) {
      for (final raw in rawSections) {
        if (raw is! Map) continue;
        final section = raw.cast<String, dynamic>();
        final lines = <PayslipLine>[];
        final rawLines = section['lines'];
        if (rawLines is List) {
          for (final item in rawLines) {
            if (item is! Map) continue;
            final line = item.cast<String, dynamic>();
            lines.add(
              PayslipLine(
                label: line['label'] as String? ?? '',
                amount: (line['amount'] as num?)?.toInt() ?? 0,
                indent: line['indent'] == true,
                isHeading: line['isHeading'] == true,
              ),
            );
          }
        }
        sections.add(
          PayslipSection(
            title: section['title'] as String? ?? '',
            lines: lines,
            total: (section['total'] as num?)?.toInt() ?? 0,
          ),
        );
      }
    }
    final statusName = json['status'] as String?;
    final status = PayslipStatus.values.firstWhere(
      (value) => value.name == statusName,
      orElse: () => PayslipStatus.received,
    );
    return Payslip(
      id: json['id'] as String? ?? '',
      issuedAt: DateTime.fromMillisecondsSinceEpoch(
        (json['issuedAt'] as num?)?.toInt() ?? 0,
      ),
      netAmount: (json['netAmount'] as num?)?.toInt() ?? 0,
      status: status,
      employeeName: json['employeeName'] as String?,
      sections: sections,
    );
  }
}
