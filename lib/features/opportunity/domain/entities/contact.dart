/// Person at a [Partner] who is the contact for an opportunity.
class Contact {
  const Contact({
    required this.id,
    required this.name,
    required this.partnerName,
    this.position = '',
    this.phone = '',
    this.email = '',
  });

  final String id;
  final String name;

  /// Partner the contact belongs to, by name so the form can select it from a
  /// plain option list.
  final String partnerName;

  final String position;
  final String phone;
  final String email;
}
