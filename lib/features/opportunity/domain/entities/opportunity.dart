/// Stage of a sales opportunity.
///
/// [draft] is what the create form saves; the other three are the states the
/// history filter offers.
enum OpportunityStatus { draft, inProgress, won, cancelled }

/// One sales opportunity as it appears on the "Riwayat peluang" list.
class Opportunity {
  const Opportunity({
    required this.id,
    required this.code,
    required this.name,
    required this.partnerName,
    required this.estimatedRevenue,
    required this.createdAt,
    required this.status,
  });

  final String id;

  /// Business code shown above the title, e.g. `PLG-0012`.
  final String code;

  final String name;

  /// Customer ("mitra usaha") the opportunity belongs to.
  final String partnerName;

  /// Expected revenue in rupiah, rendered as `Rp45.000.000`.
  final int estimatedRevenue;

  final DateTime createdAt;

  final OpportunityStatus status;
}
