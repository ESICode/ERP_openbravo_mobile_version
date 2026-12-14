/// One HR announcement returned by `/api/announcements`.
class Announcement {
  const Announcement({
    required this.id,
    required this.title,
    required this.description,
    this.categoryTitle = '',
    this.organizationName = '',
    this.active = false,
    this.startDate,
    this.endDate,
    this.createdAt,
    this.createdBy = '',
  });

  final String id;
  final String title;
  final String description;
  final String categoryTitle;
  final String organizationName;
  final bool active;
  final DateTime? startDate;
  final DateTime? endDate;
  final DateTime? createdAt;
  final String createdBy;

  bool get isActive => active;

  /// Organization as shown in the UI.
  ///
  /// The middleware uses `*` for announcements that apply to every
  /// organization, so that sentinel is treated as "no organization" instead of
  /// being rendered as a publisher.
  String get displayOrganization {
    final value = organizationName.trim();
    return value == '*' ? '' : value;
  }

  bool get hasOrganization => displayOrganization.isNotEmpty;

  /// Publication date used to show the newest announcements first.
  DateTime? get primaryDate => createdAt ?? startDate;
}
