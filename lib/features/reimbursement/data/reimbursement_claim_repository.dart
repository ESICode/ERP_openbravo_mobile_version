import 'package:sqflite_sqlcipher/sqflite.dart';

import '../../../../core/storage/app_database.dart';
import '../../medical_claim/domain/entities/medical_claim.dart';
import '../domain/entities/reimbursement_claim.dart';

/// Local-only reimbursement-claim storage.
///
/// Rows live in the encrypted on-device database and survive logout, so the
/// employee and the HR approver share the same source of truth.
class ReimbursementClaimRepository {
  ReimbursementClaimRepository({required AppDatabase database})
    : _database = database;

  final AppDatabase _database;

  Future<List<ReimbursementClaim>> all() async {
    final db = await _database.database;
    final rows = await db.query(
      AppDatabase.reimbursementClaimsTable,
      orderBy: 'submitted_at DESC',
    );
    return [for (final row in rows) fromRow(row)];
  }

  /// Inserts a pending claim owned by the signed-in employee.
  Future<ReimbursementClaim> add({
    required String title,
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
      final claim = ReimbursementClaim(
        id: 'RB-${now.year}-${nextNumber.toString().padLeft(3, '0')}',
        employeeName: employeeName,
        employeePosition: employeePosition,
        title: title,
        amount: amount,
        description: description,
        submittedAt: now,
        status: MedicalClaimStatus.pending,
        attachmentName: attachmentName,
        attachmentIsPdf: attachmentIsPdf,
      );
      await txn.insert(AppDatabase.reimbursementClaimsTable, toRow(claim));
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
      AppDatabase.reimbursementClaimsTable,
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
    final prefix = 'RB-$year-';
    final rows = await txn.query(
      AppDatabase.reimbursementClaimsTable,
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
  static Map<String, Object?> toRow(ReimbursementClaim claim) => {
    'id': claim.id,
    'employee_name': claim.employeeName,
    'employee_position': claim.employeePosition,
    'title': claim.title,
    'amount': claim.amount,
    'description': claim.description,
    'submitted_at': claim.submittedAt.millisecondsSinceEpoch,
    'status': claim.status.name,
    'attachment_name': claim.attachmentName,
    'attachment_is_pdf': claim.attachmentIsPdf ? 1 : 0,
    'hr_note': claim.hrNote,
  };

  static ReimbursementClaim fromRow(Map<String, Object?> row) {
    return ReimbursementClaim(
      id: row['id'] as String,
      employeeName: row['employee_name'] as String,
      employeePosition: row['employee_position'] as String? ?? '',
      title: row['title'] as String,
      amount: row['amount'] as int,
      description: row['description'] as String,
      submittedAt: DateTime.fromMillisecondsSinceEpoch(
        row['submitted_at'] as int,
      ),
      status: _status(row['status'] as String? ?? ''),
      attachmentName: row['attachment_name'] as String? ?? '',
      attachmentIsPdf: (row['attachment_is_pdf'] as int? ?? 1) != 0,
      hrNote: row['hr_note'] as String? ?? '',
    );
  }

  static MedicalClaimStatus _status(String value) {
    for (final status in MedicalClaimStatus.values) {
      if (status.name == value) return status;
    }
    return MedicalClaimStatus.pending;
  }
}
