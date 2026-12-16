import '../domain/entities/contact.dart';
import '../domain/entities/opportunity.dart';
import '../domain/entities/opportunity_task.dart';
import '../domain/entities/partner.dart';

/// Sample rows for the opportunity screens.
///
/// There is no opportunity endpoint yet, so these stand in for the middleware
/// response: the four December cards from the mock plus two November ones so the
/// period filter has something to hide. PLG-0011 and its three tasks mirror the
/// "Detail" and "Daftar riwayat task" mocks.
abstract final class OpportunityFixtures {
  static final List<Opportunity> opportunities = [
    Opportunity(
      id: 'plg-0012',
      code: 'PLG-0012',
      name: 'Pengadaan meja kantor',
      partnerName: 'PT Sinar Abadi',
      estimatedRevenue: 45000000,
      createdAt: DateTime(2026, 12, 8),
      status: OpportunityStatus.won,
      documentNumber: 'PEN-2026-012',
      organization: 'Batavia',
      currency: 'IDR',
      targetDate: DateTime(2027, 1, 20),
      contactName: 'Andi Wijaya',
      partnerCategory: 'Pelanggan korporat',
      owner: 'Raka Pratama',
      coOwner: 'Dina Maharani',
      notes: 'Pengadaan meja untuk lantai tiga dan empat.',
    ),
    Opportunity(
      id: 'plg-0011',
      code: 'PLG-0011',
      name: 'Kursi ruang rapat',
      partnerName: 'CV Ruang Kreatif',
      estimatedRevenue: 18500000,
      createdAt: DateTime(2026, 12, 7),
      status: OpportunityStatus.inProgress,
      documentNumber: 'PEN-2026-011',
      organization: 'Batavia',
      currency: 'IDR',
      targetDate: DateTime(2026, 12, 18),
      contactName: 'Nadia Putri',
      partnerCategory: 'Pelanggan korporat',
      owner: 'Raka Pratama',
      coOwner: 'Dina Maharani',
      notes: 'Konfirmasi jumlah kursi sebelum kirim penawaran.',
    ),
    Opportunity(
      id: 'plg-0010',
      code: 'PLG-0010',
      name: 'Lemari arsip cabang',
      partnerName: 'PT Cipta Sejahtera',
      estimatedRevenue: 24000000,
      createdAt: DateTime(2026, 12, 5, 9, 15),
      status: OpportunityStatus.won,
      documentNumber: 'PEN-2026-010',
      organization: 'Batavia',
      currency: 'IDR',
      targetDate: DateTime(2026, 12, 30),
      contactName: 'Budi Santoso',
      partnerCategory: 'Pelanggan korporat',
      owner: 'Jovi Pratama',
      coOwner: 'Ayu Lestari',
      notes: 'Pengiriman bertahap ke dua cabang.',
    ),
    Opportunity(
      id: 'plg-0009',
      code: 'PLG-0009',
      name: 'Meja resepsionis',
      partnerName: 'PT Maju Bersama',
      estimatedRevenue: 12000000,
      createdAt: DateTime(2026, 12, 3),
      status: OpportunityStatus.cancelled,
      documentNumber: 'PEN-2026-009',
      organization: 'ESI Group',
      currency: 'IDR',
      targetDate: DateTime(2026, 12, 15),
      contactName: 'Andi Wijaya',
      partnerCategory: 'Retail',
      owner: 'Ayu Lestari',
      notes: 'Dibatalkan karena anggaran mitra dipotong.',
    ),
    Opportunity(
      id: 'plg-0008',
      code: 'PLG-0008',
      name: 'Renovasi ruang pelatihan',
      partnerName: 'PT Nusantara Jaya',
      estimatedRevenue: 32000000,
      createdAt: DateTime(2026, 11, 21),
      status: OpportunityStatus.won,
      documentNumber: 'PEN-2026-008',
      organization: 'Batavia',
      currency: 'IDR',
      targetDate: DateTime(2026, 12, 5),
      contactName: 'Budi Santoso',
      partnerCategory: 'Pelanggan korporat',
      owner: 'Rizky Hidayat',
      coOwner: 'Raka Pratama',
      notes: 'Sudah selesai dan ditagihkan.',
    ),
    Opportunity(
      id: 'plg-0007',
      code: 'PLG-0007',
      name: 'Partisi kantor lantai dua',
      partnerName: 'Koperasi Sejahtera',
      estimatedRevenue: 8500000,
      createdAt: DateTime(2026, 11, 9),
      status: OpportunityStatus.draft,
      documentNumber: 'PEN-2026-007',
      organization: 'Edifly',
      currency: 'IDR',
      targetDate: DateTime(2027, 1, 10),
      contactName: 'Rina Kartika',
      partnerCategory: 'Distributor',
      owner: 'Jovi Pratama',
      notes: 'Menunggu hasil survei lokasi.',
    ),
  ];

  /// Tasks shown on the PLG-0011 detail, matching "Daftar riwayat task".
  static final List<OpportunityTask> tasks = [
    OpportunityTask(
      id: 'tsk-0001',
      documentNumber: '000029347',
      organization: 'Batavia',
      title: 'Tindak lanjut penawaran kursi',
      type: OpportunityTaskType.phone,
      status: OpportunityTaskStatus.planned,
      startDate: DateTime(2026, 12, 7),
      dueDate: DateTime(2026, 12, 9),
      startTime: '10:00',
      reminder: '15 menit',
      duration: '30 menit',
      assignee: 'Syelly Nawlina',
      pic: 'Nadia Putri',
      opportunityId: 'plg-0011',
      description:
          'Hubungi Nadia untuk menanyakan tanggapan atas penawaran dan '
          'mencatat langkah berikutnya.',
      createdAt: DateTime(2026, 12, 7, 9, 41),
    ),
    OpportunityTask(
      id: 'tsk-0002',
      documentNumber: '000029348',
      organization: 'Batavia',
      title: 'Desain halaman pengajuan cuti',
      type: OpportunityTaskType.meeting,
      status: OpportunityTaskStatus.inProgress,
      startDate: DateTime(2026, 10, 26),
      dueDate: DateTime(2026, 10, 26),
      startTime: '13:30',
      reminder: '30 menit',
      duration: '45 menit',
      assignee: 'Syelly Nawlina',
      pic: 'Nadia Putri',
      opportunityId: 'plg-0011',
      description: 'Rapat desain halaman pengajuan cuti bersama tim produk.',
      createdAt: DateTime(2026, 10, 26, 8, 15),
    ),
    OpportunityTask(
      id: 'tsk-0003',
      documentNumber: '000029349',
      organization: 'Batavia',
      title: 'Tindak lanjut penawaran kursi',
      type: OpportunityTaskType.task,
      status: OpportunityTaskStatus.completed,
      startDate: DateTime(2026, 10, 26),
      dueDate: DateTime(2026, 10, 26),
      startTime: '09:00',
      reminder: '1 hari',
      duration: '20 menit',
      assignee: 'Syelly Nawlina',
      pic: 'Nadia Putri',
      opportunityId: 'plg-0011',
      description: 'Rekap hasil negosiasi dan kirim ringkasan ke atasan.',
      createdAt: DateTime(2026, 10, 26, 7, 58),
    ),
  ];

  static const List<Partner> partners = [
    Partner(
      id: 'ptr-1',
      name: 'PT Sinar Abadi',
      code: 'MIT-0182',
      category: 'Korporat',
      taxNumber: '01.234.567.8-901.000',
      phone: '021-5550182',
      email: 'purchasing@sinarabadi.co.id',
      address: 'Jl. Gatot Subroto No. 12, Jakarta Selatan',
    ),
    Partner(
      id: 'ptr-2',
      name: 'CV Ruang Kreatif',
      code: 'MIT-0183',
      category: 'Distributor',
      phone: '021-5550183',
      email: 'hello@ruangkreatif.id',
      address: 'Jl. Kemang Raya No. 8, Jakarta Selatan',
    ),
    Partner(
      id: 'ptr-3',
      name: 'PT Cipta Sejahtera',
      code: 'MIT-0184',
      category: 'Korporat',
      phone: '021-5550184',
      email: 'admin@ciptasejahtera.co.id',
      address: 'Jl. TB Simatupang No. 21, Jakarta Selatan',
    ),
    Partner(
      id: 'ptr-4',
      name: 'PT Maju Bersama',
      code: 'MIT-0185',
      category: 'Retail',
      phone: '021-5550185',
      email: 'info@majubersama.co.id',
      address: 'Jl. Fatmawati No. 45, Jakarta Selatan',
    ),
  ];

  static const List<Contact> contacts = [
    Contact(
      id: 'ctc-1',
      name: 'Andi Wijaya',
      partnerName: 'PT Sinar Abadi',
      position: 'Manajer Pengadaan',
      phone: '0812-3456-7890',
      email: 'andi@sinarabadi.co.id',
    ),
    Contact(
      id: 'ctc-2',
      name: 'Rina Kartika',
      partnerName: 'CV Ruang Kreatif',
      position: 'Pemilik',
      phone: '0813-2211-3344',
      email: 'rina@ruangkreatif.id',
    ),
    Contact(
      id: 'ctc-3',
      name: 'Budi Santoso',
      partnerName: 'PT Cipta Sejahtera',
      position: 'Direktur Operasional',
      phone: '0811-9988-7766',
      email: 'budi@ciptasejahtera.co.id',
    ),
    Contact(
      id: 'ctc-4',
      name: 'Nadia Putri',
      partnerName: 'CV Ruang Kreatif',
      position: 'Manajer Operasional',
      phone: '0812-7788-9900',
      email: 'nadia@ruangkreatif.id',
    ),
  ];

  /// Organisasi offered on the opportunity and task forms.
  static const List<String> organizations = ['Himki', 'Batavia', 'ESI Group'];

  static const List<String> currencies = ['IDR', 'USD'];

  static const List<String> partnerCategories = [
    'Korporat',
    'Distributor',
    'Retail',
    'Supplier',
  ];

  /// People offered as owners, task users and PICs.
  static const List<String> people = [
    'Raka Pratama',
    'Dina Maharani',
    'Nadia Putri',
    'Syelly Nawlina',
    'Jovi Pratama',
    'Ayu Lestari',
  ];

  /// Penanggung jawab options; the first one is preselected on the form.
  static const List<String> owners = people;

  /// Task form defaults, as shown in the "Tambah Task" mock.
  static const String defaultTaskUser = 'Nadia Putri';
  static const String defaultTaskPic = 'Syelly Nawlina';
  static const String defaultTaskTime = '10:00';
  static const String defaultTaskReminder = '15 menit';
  static const String defaultTaskDuration = '30 menit';
}
