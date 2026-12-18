import 'package:sqflite_sqlcipher/sqflite.dart';

import '../../../../core/storage/app_database.dart';
import '../../domain/entities/purchase_order.dart';
import '../../domain/entities/purchase_request.dart';
import '../../domain/repositories/procurement_repository.dart';
import '../procurement_fixtures.dart';

/// Encrypted on-device storage for procurement master data, requests and
/// orders.
class SqliteProcurementRepository implements ProcurementRepository {
  SqliteProcurementRepository({required AppDatabase database})
    : _database = database;

  final AppDatabase _database;

  static const String _seedKey = 'procurement_seeded';
  static final RegExp _requestNumberPattern = RegExp(r'PR-(\d+)');
  static final RegExp _orderNumberPattern = RegExp(r'PO-(\d+)');

  Future<void>? _seeding;

  Future<Database> _db() async {
    final db = await _database.database;
    await _ensureSeeded(db);
    return db;
  }

  Future<void> _ensureSeeded(Database db) async {
    final pending = _seeding ??= _seedOnce(db);
    try {
      await pending;
    } on Object {
      if (identical(_seeding, pending)) _seeding = null;
      rethrow;
    }
  }

  Future<void> _seedOnce(Database db) async {
    await db.transaction((txn) async {
      final flag = await txn.query(
        AppDatabase.appMetaTable,
        columns: ['value'],
        where: 'key = ?',
        whereArgs: [_seedKey],
        limit: 1,
      );
      if (flag.isNotEmpty) return;

      for (
        var index = 0;
        index < ProcurementFixtures.products.length;
        index++
      ) {
        final product = ProcurementFixtures.products[index];
        await txn.insert(AppDatabase.purchaseProductsTable, {
          'id': product.id,
          'code': product.code,
          'name': product.name,
          'unit': product.unit,
          'sort_order': index,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }

      for (final request in ProcurementFixtures.requests) {
        await txn.insert(
          AppDatabase.purchaseRequestsTable,
          _requestRow(request),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
        await _replaceRequestItems(txn, request.id, request.items);
      }

      for (final order in ProcurementFixtures.orders) {
        await txn.insert(
          AppDatabase.purchaseOrdersTable,
          _orderRow(order),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
        await _replaceOrderItems(txn, order.id, order.items);
      }

      await txn.insert(AppDatabase.appMetaTable, {
        'key': _seedKey,
        'value': '1',
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }

  @override
  Future<List<PurchaseProduct>> products() async {
    final db = await _db();
    final rows = await db.query(
      AppDatabase.purchaseProductsTable,
      orderBy: 'sort_order ASC, rowid ASC',
    );
    return List.unmodifiable(rows.map(_productFromRow));
  }

  @override
  Future<List<PurchaseRequest>> requests() async {
    final db = await _db();
    final rows = await db.query(
      AppDatabase.purchaseRequestsTable,
      orderBy: 'created_at DESC, rowid DESC',
    );
    final itemsByRequest = await _allRequestItems(db);
    return List.unmodifiable([
      for (final row in rows)
        _requestFromRow(row, itemsByRequest[row['id']] ?? const []),
    ]);
  }

  @override
  Future<PurchaseRequest?> requestDetail(String id) async {
    final db = await _db();
    final rows = await db.query(
      AppDatabase.purchaseRequestsTable,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final itemRows = await db.query(
      AppDatabase.purchaseRequestItemsTable,
      where: 'request_id = ?',
      whereArgs: [id],
      orderBy: 'sort_order ASC, id ASC',
    );
    return _requestFromRow(
      rows.first,
      List.unmodifiable(itemRows.map(_requestItemFromRow)),
    );
  }

  @override
  Future<String> nextRequestNumber() async {
    final db = await _db();
    return _nextNumber(
      db,
      AppDatabase.purchaseRequestsTable,
      _requestNumberPattern,
      'PR',
    );
  }

  @override
  Future<PurchaseRequest> createRequest(PurchaseRequestInput input) async {
    final db = await _db();
    return db.transaction((txn) async {
      final number = await _nextNumber(
        txn,
        AppDatabase.purchaseRequestsTable,
        _requestNumberPattern,
        'PR',
      );
      final request = PurchaseRequest(
        id: number.toLowerCase(),
        number: number,
        title: input.title,
        requester: input.requester,
        description: input.description,
        neededDate: _dateOnly(input.neededDate),
        status: PurchaseRequestStatus.draft,
        createdAt: DateTime.now(),
        items: List.unmodifiable(input.items),
      );
      await txn.insert(
        AppDatabase.purchaseRequestsTable,
        _requestRow(request),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await _replaceRequestItems(txn, request.id, request.items);
      return request;
    });
  }

  @override
  Future<void> updateRequest(String id, PurchaseRequestInput input) async {
    final db = await _db();
    await db.transaction((txn) async {
      final rows = await txn.query(
        AppDatabase.purchaseRequestsTable,
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw StateError('Purchase request $id not found');
      }
      await txn.update(
        AppDatabase.purchaseRequestsTable,
        {
          'title': input.title,
          'requester': input.requester,
          'description': input.description,
          'needed_date': _dateOnly(input.neededDate).millisecondsSinceEpoch,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
      await _replaceRequestItems(txn, id, input.items);
    });
  }

  @override
  Future<void> deleteRequest(String id) async {
    final db = await _db();
    await db.transaction((txn) async {
      await txn.delete(
        AppDatabase.purchaseRequestItemsTable,
        where: 'request_id = ?',
        whereArgs: [id],
      );
      await txn.delete(
        AppDatabase.purchaseRequestsTable,
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }

  @override
  Future<List<PurchaseOrder>> orders() async {
    final db = await _db();
    final rows = await db.query(
      AppDatabase.purchaseOrdersTable,
      orderBy: 'order_date DESC, created_at DESC, rowid DESC',
    );
    final itemsByOrder = await _allOrderItems(db);
    return List.unmodifiable([
      for (final row in rows)
        _orderFromRow(row, itemsByOrder[row['id']] ?? const []),
    ]);
  }

  @override
  Future<PurchaseOrder?> orderDetail(String id) async {
    final db = await _db();
    final rows = await db.query(
      AppDatabase.purchaseOrdersTable,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final itemRows = await db.query(
      AppDatabase.purchaseOrderItemsTable,
      where: 'order_id = ?',
      whereArgs: [id],
      orderBy: 'sort_order ASC, id ASC',
    );
    return _orderFromRow(
      rows.first,
      List.unmodifiable(itemRows.map(_orderItemFromRow)),
    );
  }

  @override
  Future<String> nextOrderNumber() async {
    final db = await _db();
    return _nextNumber(
      db,
      AppDatabase.purchaseOrdersTable,
      _orderNumberPattern,
      'PO',
    );
  }

  @override
  Future<PurchaseOrder> createOrder({
    required String vendor,
    required DateTime orderDate,
    required DateTime deliveryDate,
    required PurchaseOrderStatus status,
    required List<PurchaseOrderItem> items,
  }) async {
    final db = await _db();
    return db.transaction((txn) async {
      final number = await _nextNumber(
        txn,
        AppDatabase.purchaseOrdersTable,
        _orderNumberPattern,
        'PO',
      );
      final order = PurchaseOrder(
        id: number.toLowerCase(),
        number: number,
        vendor: vendor,
        orderDate: _dateOnly(orderDate),
        deliveryDate: _dateOnly(deliveryDate),
        status: status,
        createdAt: DateTime.now(),
        items: List.unmodifiable(items),
      );
      await txn.insert(
        AppDatabase.purchaseOrdersTable,
        _orderRow(order),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await _replaceOrderItems(txn, order.id, order.items);
      return order;
    });
  }

  @override
  Future<void> updateOrder(PurchaseOrder order) async {
    final db = await _db();
    await db.transaction((txn) async {
      await txn.insert(
        AppDatabase.purchaseOrdersTable,
        _orderRow(order),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await _replaceOrderItems(txn, order.id, order.items);
    });
  }

  @override
  Future<void> deleteOrder(String id) async {
    final db = await _db();
    await db.transaction((txn) async {
      await txn.delete(
        AppDatabase.purchaseOrderItemsTable,
        where: 'order_id = ?',
        whereArgs: [id],
      );
      await txn.delete(
        AppDatabase.purchaseOrdersTable,
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }

  Future<Map<String, List<PurchaseRequestItem>>> _allRequestItems(
    Database db,
  ) async {
    final rows = await db.query(
      AppDatabase.purchaseRequestItemsTable,
      orderBy: 'request_id ASC, sort_order ASC, id ASC',
    );
    final grouped = <String, List<PurchaseRequestItem>>{};
    for (final row in rows) {
      final requestId = row['request_id'] as String? ?? '';
      grouped
          .putIfAbsent(requestId, () => <PurchaseRequestItem>[])
          .add(_requestItemFromRow(row));
    }
    return grouped;
  }

  Future<Map<String, List<PurchaseOrderItem>>> _allOrderItems(
    Database db,
  ) async {
    final rows = await db.query(
      AppDatabase.purchaseOrderItemsTable,
      orderBy: 'order_id ASC, sort_order ASC, id ASC',
    );
    final grouped = <String, List<PurchaseOrderItem>>{};
    for (final row in rows) {
      final orderId = row['order_id'] as String? ?? '';
      grouped
          .putIfAbsent(orderId, () => <PurchaseOrderItem>[])
          .add(_orderItemFromRow(row));
    }
    return grouped;
  }

  Future<void> _replaceRequestItems(
    DatabaseExecutor executor,
    String requestId,
    List<PurchaseRequestItem> items,
  ) async {
    await executor.delete(
      AppDatabase.purchaseRequestItemsTable,
      where: 'request_id = ?',
      whereArgs: [requestId],
    );
    for (var index = 0; index < items.length; index++) {
      final item = items[index];
      await executor.insert(AppDatabase.purchaseRequestItemsTable, {
        'request_id': requestId,
        'product_id': item.productId,
        'product_name': item.productName,
        'product_code': item.productCode,
        'unit': item.unit,
        'quantity': item.quantity,
        'sort_order': index,
      });
    }
  }

  Future<void> _replaceOrderItems(
    DatabaseExecutor executor,
    String orderId,
    List<PurchaseOrderItem> items,
  ) async {
    await executor.delete(
      AppDatabase.purchaseOrderItemsTable,
      where: 'order_id = ?',
      whereArgs: [orderId],
    );
    for (var index = 0; index < items.length; index++) {
      final item = items[index];
      await executor.insert(AppDatabase.purchaseOrderItemsTable, {
        'order_id': orderId,
        'line_number': item.lineNumber,
        'product_id': item.productId,
        'product_name': item.productName,
        'product_code': item.productCode,
        'unit': item.unit,
        'quantity': item.quantity,
        'sort_order': index,
      });
    }
  }

  Future<String> _nextNumber(
    DatabaseExecutor executor,
    String table,
    RegExp pattern,
    String prefix,
  ) async {
    final rows = await executor.query(table, columns: ['number']);
    var highest = 0;
    for (final row in rows) {
      final number = row['number'];
      if (number is! String) continue;
      final match = pattern.firstMatch(number.trim());
      if (match == null) continue;
      final value = int.tryParse(match.group(1) ?? '');
      if (value != null && value > highest) highest = value;
    }
    final next = (highest + 1).toString().padLeft(4, '0');
    return '$prefix-$next';
  }

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static Map<String, Object?> _requestRow(PurchaseRequest request) => {
    'id': request.id,
    'number': request.number,
    'title': request.title,
    'requester': request.requester,
    'description': request.description,
    'needed_date': _dateOnly(request.neededDate).millisecondsSinceEpoch,
    'status': request.status.name,
    'created_at': request.createdAt.millisecondsSinceEpoch,
  };

  static Map<String, Object?> _orderRow(PurchaseOrder order) => {
    'id': order.id,
    'number': order.number,
    'vendor': order.vendor,
    'order_date': _dateOnly(order.orderDate).millisecondsSinceEpoch,
    'delivery_date': _dateOnly(order.deliveryDate).millisecondsSinceEpoch,
    'status': order.status.name,
    'created_at': order.createdAt.millisecondsSinceEpoch,
  };

  static PurchaseProduct _productFromRow(Map<String, Object?> row) =>
      PurchaseProduct(
        id: row['id'] as String? ?? '',
        code: row['code'] as String? ?? '',
        name: row['name'] as String? ?? '',
        unit: row['unit'] as String? ?? '',
      );

  static PurchaseRequest _requestFromRow(
    Map<String, Object?> row,
    List<PurchaseRequestItem> items,
  ) {
    final statusName = row['status'] as String? ?? '';
    return PurchaseRequest(
      id: row['id'] as String? ?? '',
      number: row['number'] as String? ?? '',
      title: row['title'] as String? ?? '',
      requester: row['requester'] as String? ?? '',
      description: row['description'] as String? ?? '',
      neededDate: DateTime.fromMillisecondsSinceEpoch(
        (row['needed_date'] as int?) ?? 0,
      ),
      status: PurchaseRequestStatus.values.firstWhere(
        (status) => status.name == statusName,
        orElse: () => PurchaseRequestStatus.draft,
      ),
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (row['created_at'] as int?) ?? 0,
      ),
      items: List.unmodifiable(items),
    );
  }

  static PurchaseRequestItem _requestItemFromRow(Map<String, Object?> row) =>
      PurchaseRequestItem(
        productId: row['product_id'] as String? ?? '',
        productName: row['product_name'] as String? ?? '',
        productCode: row['product_code'] as String? ?? '',
        unit: row['unit'] as String? ?? '',
        quantity: (row['quantity'] as int?) ?? 0,
      );

  static PurchaseOrder _orderFromRow(
    Map<String, Object?> row,
    List<PurchaseOrderItem> items,
  ) {
    final statusName = row['status'] as String? ?? '';
    return PurchaseOrder(
      id: row['id'] as String? ?? '',
      number: row['number'] as String? ?? '',
      vendor: row['vendor'] as String? ?? '',
      orderDate: DateTime.fromMillisecondsSinceEpoch(
        (row['order_date'] as int?) ?? 0,
      ),
      deliveryDate: DateTime.fromMillisecondsSinceEpoch(
        (row['delivery_date'] as int?) ?? 0,
      ),
      status: PurchaseOrderStatus.values.firstWhere(
        (status) => status.name == statusName,
        orElse: () => PurchaseOrderStatus.inProgress,
      ),
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (row['created_at'] as int?) ?? 0,
      ),
      items: List.unmodifiable(items),
    );
  }

  static PurchaseOrderItem _orderItemFromRow(Map<String, Object?> row) =>
      PurchaseOrderItem(
        lineNumber: (row['line_number'] as int?) ?? 0,
        productId: row['product_id'] as String? ?? '',
        productName: row['product_name'] as String? ?? '',
        productCode: row['product_code'] as String? ?? '',
        unit: row['unit'] as String? ?? '',
        quantity: (row['quantity'] as int?) ?? 0,
      );
}
