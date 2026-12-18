/// Master product offered by the procurement product picker.
class PurchaseProduct {
  const PurchaseProduct({
    required this.id,
    required this.code,
    required this.name,
    required this.unit,
  });

  final String id;
  final String code;
  final String name;
  final String unit;
}

/// Status of a purchase request.
enum PurchaseRequestStatus { draft, inProgress, completed }

/// One product line inside a purchase request.
class PurchaseRequestItem {
  const PurchaseRequestItem({
    required this.productId,
    required this.productName,
    required this.productCode,
    required this.unit,
    required this.quantity,
  });

  final String productId;
  final String productName;
  final String productCode;
  final String unit;
  final int quantity;
}

/// A purchase request stored on the device until a backend endpoint exists.
class PurchaseRequest {
  const PurchaseRequest({
    required this.id,
    required this.number,
    required this.title,
    required this.requester,
    required this.description,
    required this.neededDate,
    required this.status,
    required this.createdAt,
    required this.items,
  });

  final String id;
  final String number;
  final String title;
  final String requester;
  final String description;
  final DateTime neededDate;
  final PurchaseRequestStatus status;
  final DateTime createdAt;
  final List<PurchaseRequestItem> items;

  int get productCount => items.length;
}
