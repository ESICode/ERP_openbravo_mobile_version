import '../domain/entities/contact.dart';
import '../domain/entities/opportunity.dart';
import '../domain/entities/partner.dart';

/// Sample rows for the opportunity screens.
///
/// There is no opportunity endpoint yet, so these stand in for the middleware
/// response: the four December cards from the mock plus two November ones so the
/// period filter has something to hide.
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
    ),
    Opportunity(
      id: 'plg-0011',
      code: 'PLG-0011',
      name: 'Kursi ruang rapat',
      partnerName: 'CV Ruang Kreatif',
      estimatedRevenue: 18500000,
      createdAt: DateTime(2026, 12, 7),
      status: OpportunityStatus.inProgress,
    ),
    Opportunity(
      id: 'plg-0010',
      code: 'PLG-0010',
      name: 'Lemari arsip cabang',
      partnerName: 'PT Cipta Sejahtera',
      estimatedRevenue: 24000000,
      createdAt: DateTime(2026, 12, 5, 9, 15),
      status: OpportunityStatus.won,
    ),
    Opportunity(
      id: 'plg-0009',
      code: 'PLG-0009',
      name: 'Meja resepsionis',
      partnerName: 'PT Maju Bersama',
      estimatedRevenue: 12000000,
      createdAt: DateTime(2026, 12, 3),
      status: OpportunityStatus.cancelled,
    ),
    Opportunity(
      id: 'plg-0008',
      code: 'PLG-0008',
      name: 'Renovasi ruang pelatihan',
      partnerName: 'PT Nusantara Jaya',
      estimatedRevenue: 32000000,
      createdAt: DateTime(2026, 11, 21),
      status: OpportunityStatus.won,
    ),
    Opportunity(
      id: 'plg-0007',
      code: 'PLG-0007',
      name: 'Partisi kantor lantai dua',
      partnerName: 'Koperasi Sejahtera',
      estimatedRevenue: 8500000,
      createdAt: DateTime(2026, 11, 9),
      status: OpportunityStatus.draft,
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
  ];

  /// Organisasi offered on the draft form; the first one is preselected.
  static const List<String> organizations = ['Himki', 'ESI Group', 'Edifly'];

  static const List<String> currencies = ['IDR', 'USD'];

  static const List<String> partnerCategories = [
    'Korporat',
    'Distributor',
    'Retail',
    'Supplier',
  ];

  /// Penanggung jawab options; the first one is preselected on the form.
  static const List<String> owners = [
    'Jovi Pratama',
    'Ayu Lestari',
    'Rizky Hidayat',
  ];
}
