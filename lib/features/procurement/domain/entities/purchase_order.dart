/// Status of a purchase order managed in ESI ERP.
enum PurchaseOrderStatus { inProgress, completed, cancelled }

/// One numbered line on a purchase order.
class PurchaseOrderItem {
  const PurchaseOrderItem({
    required this.lineNumber,
    required this.productId,
    required this.productName,
    required this.productCode,
    required this.unit,
    required this.quantity,
  });

  final int lineNumber;
  final String productId;
  final String productName;
  final String productCode;
  final String unit;
  final int quantity;
}

/// A purchase order shown read-only in the app.
class PurchaseOrder {
  const PurchaseOrder({
    required this.id,
    required this.number,
    required this.vendor,
    required this.orderDate,
    required this.deliveryDate,
    required this.status,
    required this.createdAt,
    required this.items,
  });

  final String id;
  final String number;
  final String vendor;
  final DateTime orderDate;
  final DateTime deliveryDate;
  final PurchaseOrderStatus status;
  final DateTime createdAt;
  final List<PurchaseOrderItem> items;

  int get productCount => items.length;
}
