/// Stage of a sales opportunity.
///
/// [draft] is what the create form starts from; the other three are the states
/// the history filter offers.
enum OpportunityStatus { draft, inProgress, won, cancelled }

/// One sales opportunity as it appears on the history list and the detail page.
class Opportunity {
  const Opportunity({
    required this.id,
    required this.code,
    required this.name,
    required this.partnerName,
    required this.estimatedRevenue,
    required this.createdAt,
    required this.status,
    this.documentNumber = '',
    this.organization = '',
    this.currency = 'IDR',
    this.targetDate,
    this.contactName = '',
    this.partnerCategory = '',
    this.owner = '',
    this.coOwner = '',
    this.notes = '',
  });

  final String id;

  /// Business code shown above the title, e.g. `PLG-0012`.
  final String code;

  final String name;

  /// Customer ("mitra usaha") the opportunity belongs to.
  final String partnerName;

  /// Expected revenue in rupiah, rendered as `Rp45,000,000`.
  final int estimatedRevenue;

  final DateTime createdAt;

  final OpportunityStatus status;

  /// ERP document number from the draft form, e.g. `PEN-2026-011`.
  final String documentNumber;

  /// Organisation the opportunity belongs to, e.g. `Batavia`.
  final String organization;

  /// ISO currency code, e.g. `IDR`.
  final String currency;

  /// Completion target picked on the draft form.
  final DateTime? targetDate;

  /// Contact chosen on the draft form.
  final String contactName;

  /// Customer category chosen on the draft form, e.g. `Pelanggan korporat`.
  final String partnerCategory;

  /// Main owner and the optional co-owner.
  final String owner;
  final String coOwner;

  final String notes;
}
