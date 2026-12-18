import '../entities/purchase_order.dart';
import '../entities/purchase_request.dart';

/// Product fields needed to create or update a purchase request.
class PurchaseRequestInput {
  const PurchaseRequestInput({
    required this.title,
    required this.description,
    required this.requester,
    required this.neededDate,
    required this.items,
  });

  final String title;
  final String description;
  final String requester;
  final DateTime neededDate;
  final List<PurchaseRequestItem> items;
}

/// Encrypted on-device storage for procurement master data, requests and
/// orders.
///
/// There is no procurement endpoint yet, so the per-account SQLCipher database
/// is the source of truth. Fixtures are seeded once per account and the seed
/// flag prevents deleted fixtures from reappearing.
abstract interface class ProcurementRepository {
  Future<List<PurchaseProduct>> products();

  Future<List<PurchaseRequest>> requests();

  Future<PurchaseRequest?> requestDetail(String id);

  /// Next free `PR-0000` number, continuing after the highest stored one.
  Future<String> nextRequestNumber();

  Future<PurchaseRequest> createRequest(PurchaseRequestInput input);

  Future<void> updateRequest(String id, PurchaseRequestInput input);

  /// Deletes a purchase request and its product lines.
  Future<void> deleteRequest(String id);

  Future<List<PurchaseOrder>> orders();

  Future<PurchaseOrder?> orderDetail(String id);

  /// Next free `PO-0000` number, continuing after the highest stored one.
  Future<String> nextOrderNumber();

  Future<PurchaseOrder> createOrder({
    required String vendor,
    required DateTime orderDate,
    required DateTime deliveryDate,
    required PurchaseOrderStatus status,
    required List<PurchaseOrderItem> items,
  });

  /// Replaces an order's header and product lines.
  Future<void> updateOrder(PurchaseOrder order);

  /// Deletes a purchase order and its product lines.
  Future<void> deleteOrder(String id);
}
