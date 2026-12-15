/// Customer ("mitra usaha") of an opportunity.
class Partner {
  const Partner({
    required this.id,
    required this.name,
    required this.code,
    required this.category,
    this.taxNumber = '',
    this.phone = '',
    this.email = '',
    this.address = '',
  });

  final String id;
  final String name;

  /// Partner code from the "Pelanggan Baru" form, e.g. `MIT-0182`.
  final String code;

  /// Kategori mitra, e.g. `Korporat`.
  final String category;

  /// NPWP, optional.
  final String taxNumber;

  final String phone;
  final String email;
  final String address;
}
