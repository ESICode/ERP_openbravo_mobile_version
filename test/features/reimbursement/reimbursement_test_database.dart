import 'package:hr_app/core/storage/app_database.dart';
import 'package:hr_app/features/medical_claim/domain/entities/medical_claim.dart';
import 'package:hr_app/features/reimbursement/data/reimbursement_claim_repository.dart';
import 'package:hr_app/features/reimbursement/domain/entities/reimbursement_claim.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Opens an in-memory database with the production schema and deterministic
/// reimbursement rows for the widget tests.
Future<Database> openReimbursementTestDatabase({
  bool includeApproverRows = true,
}) async {
  sqfliteFfiInit();
  final db = await databaseFactoryFfiNoIsolate.openDatabase(
    inMemoryDatabasePath,
  );
  await AppDatabase.createSchema(db);
  await _seed(db, includeApproverRows: includeApproverRows);
  return db;
}

Future<void> _seed(Database db, {required bool includeApproverRows}) async {
  final now = DateTime.now();
  DateTime day(int value) => DateTime(now.year, now.month, value);

  final claims = <ReimbursementClaim>[
    ReimbursementClaim(
      id: 'RB-2026-012',
      employeeName: 'Syelly Nawilna',
      employeePosition: 'Web Design and SEO Spesialis',
      title: 'Perjalanan ke bandung',
      amount: 450000,
      description: 'Pembelian e-Tol, Makan Siang, dan Bensin.',
      submittedAt: day(26),
      status: MedicalClaimStatus.inReview,
      attachmentName: 'Dokumen pembayaran.pdf',
    ),
    ReimbursementClaim(
      id: 'RB-2026-011',
      employeeName: 'Syelly Nawilna',
      employeePosition: 'Web Design and SEO Spesialis',
      title: 'Perjalanan ke bandung',
      amount: 325000,
      description: 'Transportasi dan konsumsi rapat.',
      submittedAt: day(18),
      status: MedicalClaimStatus.approved,
      attachmentName: 'Kwitansi.pdf',
      hrNote: 'Disetujui sesuai kebijakan.',
    ),
    ReimbursementClaim(
      id: 'RB-2026-010',
      employeeName: 'Syelly Nawilna',
      employeePosition: 'Web Design and SEO Spesialis',
      title: 'Perjalanan ke bandung',
      amount: 185000,
      description: 'Pembelian perlengkapan kantor.',
      submittedAt: day(12),
      status: MedicalClaimStatus.rejected,
      attachmentName: 'Bukti pembayaran.pdf',
      hrNote: 'Klaim tidak sesuai kebijakan yang berlaku.',
    ),
    if (includeApproverRows) ...[
      for (var index = 0; index < 4; index++)
        ReimbursementClaim(
          id: 'RB-2026-0${20 - index}',
          employeeName: index.isEven ? 'Rizky Pratama' : 'Dewi Lestari',
          employeePosition: index.isEven ? 'Sales Executive' : 'Finance Staff',
          title: 'Perjalanan dinas ${index + 1}',
          amount: 250000 + index * 75000,
          description: 'Biaya transportasi dan konsumsi perjalanan dinas.',
          submittedAt: day(28 - index),
          status: MedicalClaimStatus.pending,
          attachmentName: 'Dokumen klaim.pdf',
        ),
      ReimbursementClaim(
        id: 'RB-2026-009',
        employeeName: 'Andi Saputra',
        employeePosition: 'Warehouse Supervisor',
        title: 'Pembelian ATK',
        amount: 175000,
        description: 'Pembelian alat tulis kantor.',
        submittedAt: day(9),
        status: MedicalClaimStatus.approved,
        attachmentName: 'Kwitansi.pdf',
      ),
    ],
  ];

  final batch = db.batch();
  for (final claim in claims) {
    batch.insert(
      AppDatabase.reimbursementClaimsTable,
      ReimbursementClaimRepository.toRow(claim),
    );
  }
  await batch.commit(noResult: true);
}
