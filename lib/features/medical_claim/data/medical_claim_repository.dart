import 'package:sqflite_sqlcipher/sqflite.dart';

import '../../../../core/storage/app_database.dart';
import '../domain/entities/medical_claim.dart';

/// Local-only medical-claim storage.
///
/// There is no medical-claim endpoint yet, so the encrypted SQLite database is
/// the source of truth. The rows survive logout and app restarts.
class MedicalClaimRepository {
  MedicalClaimRepository({required AppDatabase database})
    : _database = database;

  final AppDatabase _database;

  Future<List<MedicalClaim>> all() async {
    final db = await _database.database;
    final rows = await db.query(
      AppDatabase.medicalClaimsTable,
      orderBy: 'submitted_at DESC',
    );
    return [for (final row in rows) fromRow(row)];
  }

  /// Inserts a pending claim owned by the signed-in employee.
  Future<MedicalClaim> add({
    required MedicalClaimType type,
    required String facility,
    required int amount,
    required String description,
    required String employeeName,
    required String employeePosition,
    String attachmentName = '',
    bool attachmentIsPdf = true,
  }) async {
    final db = await _database.database;
    return db.transaction((txn) async {
      final now = DateTime.now();
      final nextNumber = await _nextNumber(txn, now.year);
      final claim = MedicalClaim(
        id: 'MC-${now.year}-${nextNumber.toString().padLeft(3, '0')}',
        employeeName: employeeName,
        employeePosition: employeePosition,
        type: type,
        facility: facility,
        amount: amount,
        description: description,
        submittedAt: now,
        status: MedicalClaimStatus.pending,
        attachmentName: attachmentName,
        attachmentIsPdf: attachmentIsPdf,
      );
      await txn.insert(AppDatabase.medicalClaimsTable, toRow(claim));
      return claim;
    });
  }

  /// Records an approver decision on one claim.
  Future<void> decide(
    String id, {
    required bool approve,
    String note = '',
  }) async {
    final db = await _database.database;
    await db.update(
      AppDatabase.medicalClaimsTable,
      {
        'status':
            (approve
                    ? MedicalClaimStatus.approved
                    : MedicalClaimStatus.rejected)
                .name,
        'hr_note': note,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> _nextNumber(Transaction txn, int year) async {
    final prefix = 'MC-$year-';
    final rows = await txn.query(
      AppDatabase.medicalClaimsTable,
      columns: ['id'],
      where: 'id LIKE ?',
      whereArgs: ['$prefix%'],
    );

    var highest = 0;
    for (final row in rows) {
      final id = row['id'] as String? ?? '';
      if (!id.startsWith(prefix)) continue;
      final value = int.tryParse(id.substring(prefix.length));
      if (value != null && value > highest) highest = value;
    }
    return highest + 1;
  }

  /// Row representation shared with the test seeding helper.
  static Map<String, Object?> toRow(MedicalClaim claim) => {
    'id': claim.id,
    'employee_name': claim.employeeName,
    'employee_position': claim.employeePosition,
    'type': claim.type.name,
    'facility': claim.facility,
    'amount': claim.amount,
    'description': claim.description,
    'submitted_at': claim.submittedAt.millisecondsSinceEpoch,
    'status': claim.status.name,
    'attachment_name': claim.attachmentName,
    'attachment_is_pdf': claim.attachmentIsPdf ? 1 : 0,
    'hr_note': claim.hrNote,
    'is_own': claim.isOwn ? 1 : 0,
  };

  static MedicalClaim fromRow(Map<String, Object?> row) {
    return MedicalClaim(
      id: row['id'] as String,
      employeeName: row['employee_name'] as String,
      employeePosition: row['employee_position'] as String? ?? '',
      type: _type(row['type'] as String? ?? ''),
      facility: row['facility'] as String,
      amount: row['amount'] as int,
      description: row['description'] as String,
      submittedAt: DateTime.fromMillisecondsSinceEpoch(
        row['submitted_at'] as int,
      ),
      status: _status(row['status'] as String? ?? ''),
      attachmentName: row['attachment_name'] as String? ?? '',
      attachmentIsPdf: (row['attachment_is_pdf'] as int? ?? 1) != 0,
      hrNote: row['hr_note'] as String? ?? '',
      isOwn: (row['is_own'] as int? ?? 1) != 0,
    );
  }

  static MedicalClaimType _type(String value) {
    for (final type in MedicalClaimType.values) {
      if (type.name == value) return type;
    }
    return MedicalClaimType.outpatient;
  }

  static MedicalClaimStatus _status(String value) {
    for (final status in MedicalClaimStatus.values) {
      if (status.name == value) return status;
    }
    return MedicalClaimStatus.pending;
  }
}
