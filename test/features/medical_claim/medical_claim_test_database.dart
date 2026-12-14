import 'package:hr_app/core/storage/app_database.dart';
import 'package:hr_app/features/medical_claim/data/medical_claim_repository.dart';
import 'package:hr_app/features/medical_claim/domain/entities/medical_claim.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Opens an in-memory database with the production schema and deterministic
/// rows for the medical-claim widget tests.
Future<Database> openMedicalClaimTestDatabase({
  bool includeApproverRows = true,
}) async {
  sqfliteFfiInit();
  // The widget tests run in fake time, so use the same-isolate factory; the
  // default FFI factory answers from an isolate the fake clock never reaches.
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

  final claims = <MedicalClaim>[
    // Signed-in employee's own history.
    MedicalClaim(
      id: 'MC-2026-012',
      employeeName: 'Syelly Nawilna',
      employeePosition: 'Web Design and SEO Spesialis',
      type: MedicalClaimType.outpatient,
      facility: 'Klinik Sehat Medika',
      amount: 450000,
      description: 'Konsultasi dokter umum dan pembelian obat.',
      submittedAt: day(26),
      status: MedicalClaimStatus.inReview,
      attachmentName: 'Dokumen pembayaran.pdf',
    ),
    MedicalClaim(
      id: 'MC-2026-011',
      employeeName: 'Syelly Nawilna',
      employeePosition: 'Web Design and SEO Spesialis',
      type: MedicalClaimType.inpatient,
      facility: 'Klinik Gigi Senyum',
      amount: 325000,
      description: 'Perawatan gigi dan pembersihan karang gigi.',
      submittedAt: day(18),
      status: MedicalClaimStatus.approved,
      attachmentName: 'Kwitansi perawatan.pdf',
      hrNote: 'Disetujui sesuai kebijakan.',
    ),
    MedicalClaim(
      id: 'MC-2026-010',
      employeeName: 'Syelly Nawilna',
      employeePosition: 'Web Design and SEO Spesialis',
      type: MedicalClaimType.outpatient,
      facility: 'Klinik Sehat Medika',
      amount: 185000,
      description: 'Pemeriksaan umum dan vitamin.',
      submittedAt: day(12),
      status: MedicalClaimStatus.rejected,
      attachmentName: 'Bukti pembayaran.pdf',
      hrNote: 'Klaim tidak sesuai kebijakan yang berlaku.',
    ),

    // Approver queue: eight waiting claims from other employees.
    if (includeApproverRows)
      for (final (index, row) in _pendingRows.indexed)
        MedicalClaim(
          id: row.$1,
          employeeName: row.$2,
          employeePosition: row.$3,
          type: index.isEven
              ? MedicalClaimType.outpatient
              : MedicalClaimType.inpatient,
          facility: 'Klinik Sehat Medika',
          amount: row.$4,
          description: 'Pemeriksaan dan pengobatan sesuai resep dokter.',
          submittedAt: day(28 - index),
          status: MedicalClaimStatus.pending,
          attachmentName: 'Dokumen klaim.pdf',
          isOwn: false,
        ),

    // Approver history.
    if (includeApproverRows) ...[
      MedicalClaim(
        id: 'MC-2026-009',
        employeeName: 'Rizky Pratama',
        employeePosition: 'Sales Executive',
        type: MedicalClaimType.outpatient,
        facility: 'Klinik Sehat Medika',
        amount: 275000,
        description: 'Konsultasi dokter dan obat resep.',
        submittedAt: day(9),
        status: MedicalClaimStatus.approved,
        attachmentName: 'Kwitansi.pdf',
        isOwn: false,
      ),
      MedicalClaim(
        id: 'MC-2026-008',
        employeeName: 'Dewi Lestari',
        employeePosition: 'Finance Staff',
        type: MedicalClaimType.inpatient,
        facility: 'Rumah Sakit Bunda',
        amount: 1250000,
        description: 'Rawat inap satu malam.',
        submittedAt: day(6),
        status: MedicalClaimStatus.rejected,
        attachmentName: 'Rincian biaya.pdf',
        isOwn: false,
      ),
      MedicalClaim(
        id: 'MC-2026-007',
        employeeName: 'Andi Saputra',
        employeePosition: 'Warehouse Supervisor',
        type: MedicalClaimType.outpatient,
        facility: 'Klinik Gigi Senyum',
        amount: 320000,
        description: 'Tambal gigi.',
        submittedAt: day(3),
        status: MedicalClaimStatus.approved,
        isOwn: false,
      ),
    ],
  ];

  final batch = db.batch();
  for (final claim in claims) {
    batch.insert(
      AppDatabase.medicalClaimsTable,
      MedicalClaimRepository.toRow(claim),
    );
  }
  await batch.commit(noResult: true);
}

const List<(String, String, String, int)> _pendingRows = [
  ('MC-2026-020', 'Syelly Nawilna', 'Web Design and SEO Spesialis', 450000),
  ('MC-2026-019', 'Syelly Nawilna', 'Web Design and SEO Spesialis', 325000),
  ('MC-2026-018', 'Syelly Nawilna', 'Web Design and SEO Spesialis', 185000),
  ('MC-2026-017', 'Rizky Pratama', 'Sales Executive', 510000),
  ('MC-2026-016', 'Dewi Lestari', 'Finance Staff', 260000),
  ('MC-2026-015', 'Andi Saputra', 'Warehouse Supervisor', 780000),
  ('MC-2026-014', 'Putri Anggraini', 'HR Staff', 195000),
  ('MC-2026-013', 'Bagus Setiawan', 'Procurement Staff', 640000),
];
