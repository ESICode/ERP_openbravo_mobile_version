import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/core/storage/app_database.dart';
import 'package:hr_app/features/procurement/data/repositories/sqlite_procurement_repository.dart';
import 'package:hr_app/features/procurement/domain/entities/purchase_order.dart';
import 'package:hr_app/features/procurement/domain/entities/purchase_request.dart';
import 'package:hr_app/features/procurement/domain/repositories/procurement_repository.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

PurchaseRequestInput _requestInput({
  String description = 'Peralatan rapat baru.',
  String requester = 'Nadia Putri',
  DateTime? neededDate,
  List<PurchaseRequestItem>? items,
}) {
  return PurchaseRequestInput(
    title: description,
    description: description,
    requester: requester,
    neededDate: neededDate ?? DateTime(2026, 12, 25),
    items:
        items ??
        const [
          PurchaseRequestItem(
            productId: 'atk-012',
            productName: 'Spidol papan tulis hitam',
            productCode: 'ATK-012',
            unit: 'Pcs',
            quantity: 12,
          ),
        ],
  );
}

PurchaseOrderItem _orderItem({
  int lineNumber = 10,
  String productId = 'atk-001',
  String name = 'Kertas A4 80 gsm',
  int quantity = 8,
}) {
  return PurchaseOrderItem(
    lineNumber: lineNumber,
    productId: productId,
    productName: name,
    productCode: productId.toUpperCase(),
    unit: 'Rim',
    quantity: quantity,
  );
}

void main() {
  setUpAll(sqfliteFfiInit);

  group('SqliteProcurementRepository', () {
    late Database db;
    late AppDatabase appDatabase;
    late SqliteProcurementRepository repository;

    setUp(() async {
      db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
      await AppDatabase.createSchema(db);
      appDatabase = AppDatabase(opener: () async => db);
      repository = SqliteProcurementRepository(database: appDatabase);
    });

    tearDown(() => db.close());

    test('seeds products, requests and orders once per account', () async {
      final products = await repository.products();
      expect(products.map((product) => product.code), [
        'ATK-001',
        'ATK-012',
        'IT-024',
        'ATK-021',
        'ATK-018',
        'ATK-032',
      ]);
      expect(products.first.name, 'Kertas A4 80 gsm');
      expect(products.first.unit, 'Rim');

      final requests = await repository.requests();
      expect(requests.map((request) => request.number), [
        'PR-0024',
        'PR-0023',
        'PR-0022',
      ]);
      expect(requests.map((request) => request.status), [
        PurchaseRequestStatus.draft,
        PurchaseRequestStatus.inProgress,
        PurchaseRequestStatus.completed,
      ]);
      expect(requests.first.requester, 'Nadia Putri');
      expect(requests.first.neededDate, DateTime(2026, 12, 22));
      expect(requests.first.items, hasLength(2));
      expect(requests.first.items.first.productName, 'Kertas A4 80 gsm');
      expect(requests.first.items.first.quantity, 10);

      final detail = await repository.requestDetail('pr-0022');
      expect(detail, isNotNull);
      expect(detail!.items.map((item) => item.productCode), [
        'ATK-021',
        'ATK-018',
        'ATK-032',
      ]);
      expect(detail.productCount, 3);
      expect(await repository.requestDetail('missing'), isNull);

      final orders = await repository.orders();
      expect(orders.map((order) => order.number), [
        'PO-0087',
        'PO-0086',
        'PO-0085',
      ]);
      expect(orders.map((order) => order.status), [
        PurchaseOrderStatus.inProgress,
        PurchaseOrderStatus.completed,
        PurchaseOrderStatus.cancelled,
      ]);
      expect(orders.first.vendor, 'PT Mitra Perlengkapan');
      expect(orders.first.orderDate, DateTime(2026, 12, 17));
      expect(orders.first.deliveryDate, DateTime(2026, 12, 21));
      expect(orders.first.items.map((item) => item.lineNumber), [10, 20]);

      final orderDetail = await repository.orderDetail('po-0086');
      expect(orderDetail, isNotNull);
      expect(orderDetail!.items, hasLength(3));
      expect(orderDetail.items.last.productName, 'Buku catatan A5');
      expect(orderDetail.items.last.quantity, 24);
      expect(await repository.orderDetail('missing'), isNull);

      expect(await repository.nextRequestNumber(), 'PR-0025');
      expect(await repository.nextOrderNumber(), 'PO-0088');

      // A fresh repository on the same database must not duplicate the seed.
      final reopened = SqliteProcurementRepository(database: appDatabase);
      expect(await reopened.products(), hasLength(6));
      expect(await reopened.requests(), hasLength(3));
      expect(await reopened.orders(), hasLength(3));
    });

    test('creates, updates and deletes purchase requests', () async {
      final created = await repository.createRequest(
        _requestInput(
          description: 'Peralatan rapat baru.',
          items: const [
            PurchaseRequestItem(
              productId: 'atk-001',
              productName: 'Kertas A4 80 gsm',
              productCode: 'ATK-001',
              unit: 'Rim',
              quantity: 5,
            ),
            PurchaseRequestItem(
              productId: 'atk-012',
              productName: 'Spidol papan tulis hitam',
              productCode: 'ATK-012',
              unit: 'Pcs',
              quantity: 2,
            ),
          ],
        ),
      );
      expect(created.id, 'pr-0025');
      expect(created.number, 'PR-0025');
      expect(created.title, 'Peralatan rapat baru.');
      expect(created.status, PurchaseRequestStatus.draft);
      expect(created.neededDate, DateTime(2026, 12, 25));
      expect(created.items, hasLength(2));
      expect(created.items.last.quantity, 2);

      expect(await repository.requests(), hasLength(4));
      expect(await repository.nextRequestNumber(), 'PR-0026');

      final stored = await repository.requestDetail('pr-0025');
      expect(stored, isNotNull);
      expect(stored!.number, 'PR-0025');
      expect(stored.items.map((item) => item.productCode), [
        'ATK-001',
        'ATK-012',
      ]);

      await repository.updateRequest(
        'pr-0025',
        _requestInput(
          description: 'Deskripsi diperbarui.',
          requester: 'Nadia Putri',
          neededDate: DateTime(2026, 12, 28),
          items: const [
            PurchaseRequestItem(
              productId: 'atk-021',
              productName: 'Map ordner A4',
              productCode: 'ATK-021',
              unit: 'Pcs',
              quantity: 4,
            ),
          ],
        ),
      );

      final updated = await repository.requestDetail('pr-0025');
      expect(updated, isNotNull);
      expect(updated!.number, 'PR-0025');
      expect(
        updated.createdAt.millisecondsSinceEpoch,
        created.createdAt.millisecondsSinceEpoch,
      );
      expect(updated.status, PurchaseRequestStatus.draft);
      expect(updated.title, 'Deskripsi diperbarui.');
      expect(updated.description, 'Deskripsi diperbarui.');
      expect(updated.neededDate, DateTime(2026, 12, 28));
      expect(updated.items, hasLength(1));
      expect(updated.items.first.productName, 'Map ordner A4');
      expect(updated.items.first.quantity, 4);
      expect(await repository.requests(), hasLength(4));

      await expectLater(
        repository.updateRequest('missing', _requestInput()),
        throwsStateError,
      );

      await repository.deleteRequest('pr-0025');
      expect(await repository.requestDetail('pr-0025'), isNull);
      expect(await repository.requests(), hasLength(3));
      final orphanItems = await db.query(
        AppDatabase.purchaseRequestItemsTable,
        where: 'request_id = ?',
        whereArgs: ['pr-0025'],
      );
      expect(orphanItems, isEmpty);
      // Numbering continues after the highest remaining document so a deleted
      // document's number is not silently reused while newer ones exist.
      expect(await repository.nextRequestNumber(), 'PR-0025');
    });

    test('deleted request fixtures are not recreated on reopen', () async {
      for (final request in await repository.requests()) {
        await repository.deleteRequest(request.id);
      }
      expect(await repository.requests(), isEmpty);

      final reopened = SqliteProcurementRepository(database: appDatabase);
      expect(await reopened.requests(), isEmpty);
    });

    test('creates, updates and deletes purchase orders', () async {
      final created = await repository.createOrder(
        vendor: 'PT Uji Coba',
        orderDate: DateTime(2026, 12, 19, 15, 30),
        deliveryDate: DateTime(2026, 12, 24, 9),
        status: PurchaseOrderStatus.inProgress,
        items: [
          _orderItem(),
          _orderItem(
            lineNumber: 20,
            productId: 'it-024',
            name: 'Toner printer 85A',
            quantity: 3,
          ),
        ],
      );
      expect(created.id, 'po-0088');
      expect(created.number, 'PO-0088');
      expect(created.orderDate, DateTime(2026, 12, 19));
      expect(created.deliveryDate, DateTime(2026, 12, 24));
      expect(created.items, hasLength(2));
      expect(await repository.orders(), hasLength(4));
      expect(await repository.nextOrderNumber(), 'PO-0089');

      final updated = PurchaseOrder(
        id: created.id,
        number: created.number,
        vendor: 'PT Vendor Diperbarui',
        orderDate: DateTime(2026, 12, 20),
        deliveryDate: DateTime(2026, 12, 27),
        status: PurchaseOrderStatus.completed,
        createdAt: created.createdAt,
        items: [
          _orderItem(
            lineNumber: 10,
            productId: 'atk-021',
            name: 'Map ordner A4',
            quantity: 6,
          ),
        ],
      );
      await repository.updateOrder(updated);

      final stored = await repository.orderDetail('po-0088');
      expect(stored, isNotNull);
      expect(stored!.vendor, 'PT Vendor Diperbarui');
      expect(stored.orderDate, DateTime(2026, 12, 20));
      expect(stored.deliveryDate, DateTime(2026, 12, 27));
      expect(stored.status, PurchaseOrderStatus.completed);
      expect(stored.items, hasLength(1));
      expect(stored.items.first.productName, 'Map ordner A4');
      expect(stored.items.first.quantity, 6);

      await repository.deleteOrder('po-0088');
      expect(await repository.orderDetail('po-0088'), isNull);
      expect(await repository.orders(), hasLength(3));
      final orphanItems = await db.query(
        AppDatabase.purchaseOrderItemsTable,
        where: 'order_id = ?',
        whereArgs: ['po-0088'],
      );
      expect(orphanItems, isEmpty);
    });

    test('deleted order fixtures are not recreated on reopen', () async {
      for (final order in await repository.orders()) {
        await repository.deleteOrder(order.id);
      }
      expect(await repository.orders(), isEmpty);

      final reopened = SqliteProcurementRepository(database: appDatabase);
      expect(await reopened.orders(), isEmpty);
    });
  });

  test('each account has isolated procurement data', () async {
    final dir = await Directory.systemTemp.createTemp('procurement_db_test_');
    final paths = {
      'account-a': p.join(dir.path, 'account-a.db'),
      'account-b': p.join(dir.path, 'account-b.db'),
    };
    final opened = <Database>[];
    final scoped = AppDatabase(
      accountOpener: (accountId) async {
        final openedDb = await databaseFactoryFfi.openDatabase(
          paths[accountId]!,
          options: OpenDatabaseOptions(
            version: 1,
            onCreate: (db, _) => AppDatabase.createSchema(db),
          ),
        );
        opened.add(openedDb);
        return openedDb;
      },
    );
    addTearDown(() async {
      await scoped.close();
      for (final item in opened) {
        if (item.isOpen) await item.close();
      }
      await dir.delete(recursive: true);
    });

    await scoped.switchAccount('account-a');
    final repoA = SqliteProcurementRepository(database: scoped);
    expect(await repoA.requests(), hasLength(3));
    final created = await repoA.createRequest(_requestInput());
    expect(created.number, 'PR-0025');
    await repoA.deleteRequest('pr-0024');

    await scoped.switchAccount('account-b');
    final repoB = SqliteProcurementRepository(database: scoped);
    final bRequests = await repoB.requests();
    expect(bRequests.map((request) => request.number), [
      'PR-0024',
      'PR-0023',
      'PR-0022',
    ]);
    expect(await repoB.products(), hasLength(6));
    expect(await repoB.orders(), hasLength(3));

    await scoped.switchAccount('account-a');
    final reopenedA = SqliteProcurementRepository(database: scoped);
    final aRequests = await reopenedA.requests();
    expect(aRequests.map((request) => request.number), [
      'PR-0025',
      'PR-0023',
      'PR-0022',
    ]);
    expect(await reopenedA.requestDetail('pr-0024'), isNull);
    expect(await reopenedA.requestDetail('pr-0025'), isNotNull);
  });
}
