import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/app/providers.dart';
import 'package:hr_app/core/storage/app_database.dart';
import 'package:hr_app/features/auth/domain/entities/auth_session.dart';
import 'package:hr_app/features/auth/presentation/state/auth_controller.dart';
import 'package:hr_app/features/procurement/domain/entities/purchase_order.dart';
import 'package:hr_app/features/procurement/domain/entities/purchase_request.dart';
import 'package:hr_app/features/procurement/domain/repositories/procurement_repository.dart';
import 'package:hr_app/features/procurement/procurement_providers.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _me = AuthSession(
  userId: '42',
  username: 'nadia@example.com',
  displayName: 'Nadia Putri',
);

PurchaseRequestInput _requestInput({
  String description = 'Peralatan rapat baru.',
  List<PurchaseRequestItem>? items,
}) {
  return PurchaseRequestInput(
    title: description,
    description: description,
    requester: 'Nadia Putri',
    neededDate: DateTime(2026, 12, 25),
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

ProviderContainer _container(AppDatabase database) {
  return ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWithValue(database),
      currentSessionProvider.overrideWithValue(_me),
    ],
  );
}

void main() {
  setUpAll(sqfliteFfiInit);

  late Database db;
  late AppDatabase appDatabase;

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await AppDatabase.createSchema(db);
    appDatabase = AppDatabase(opener: () async => db);
  });

  tearDown(() => db.close());

  test('exposes products and the seeded request/order lists', () async {
    final container = _container(appDatabase);
    addTearDown(container.dispose);

    final products = await container.read(purchaseProductsProvider.future);
    expect(products, hasLength(6));
    expect(products.first.code, 'ATK-001');

    final requests = await container.read(purchaseRequestsProvider.future);
    expect(requests.map((request) => request.number), [
      'PR-0024',
      'PR-0023',
      'PR-0022',
    ]);
    expect(
      container.read(purchaseRequestDetailProvider('pr-0024')).value?.title,
      'Perlengkapan ruang rapat',
    );

    final orders = await container.read(purchaseOrdersProvider.future);
    expect(orders.map((order) => order.number), [
      'PO-0087',
      'PO-0086',
      'PO-0085',
    ]);
    expect(
      container.read(purchaseOrderDetailProvider('po-0087')).value?.vendor,
      'PT Mitra Perlengkapan',
    );
  });

  test(
    'purchase request mutations update state and detail in memory',
    () async {
      final container = _container(appDatabase);
      addTearDown(container.dispose);

      await container.read(purchaseRequestsProvider.future);
      final notifier = container.read(purchaseRequestsProvider.notifier);
      expect(await notifier.nextNumber(), 'PR-0025');

      final created = await notifier.create(_requestInput());
      expect(created.number, 'PR-0025');
      var rows = container.read(purchaseRequestsProvider).value!;
      expect(rows, hasLength(4));
      expect(rows.first.id, 'pr-0025');
      expect(
        container.read(purchaseRequestDetailProvider('pr-0025')).value?.title,
        'Peralatan rapat baru.',
      );
      expect(await notifier.nextNumber(), 'PR-0026');

      await notifier.updateRequest(
        'pr-0025',
        _requestInput(
          description: 'Deskripsi diperbarui.',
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
      rows = container.read(purchaseRequestsProvider).value!;
      expect(rows, hasLength(4));
      final updated = container
          .read(purchaseRequestDetailProvider('pr-0025'))
          .value!;
      expect(updated.title, 'Deskripsi diperbarui.');
      expect(updated.status, PurchaseRequestStatus.draft);
      expect(updated.items.single.quantity, 4);

      await notifier.delete('pr-0025');
      rows = container.read(purchaseRequestsProvider).value!;
      expect(rows, hasLength(3));
      expect(
        container.read(purchaseRequestDetailProvider('pr-0025')).value,
        isNull,
      );
    },
  );

  test('purchase order mutations update state and detail in memory', () async {
    final container = _container(appDatabase);
    addTearDown(container.dispose);

    await container.read(purchaseOrdersProvider.future);
    final notifier = container.read(purchaseOrdersProvider.notifier);
    expect(
      await notifier.createOrder(
        vendor: 'PT Uji Coba',
        orderDate: DateTime(2026, 12, 19),
        deliveryDate: DateTime(2026, 12, 24),
        status: PurchaseOrderStatus.inProgress,
        items: const [
          PurchaseOrderItem(
            lineNumber: 10,
            productId: 'atk-001',
            productName: 'Kertas A4 80 gsm',
            productCode: 'ATK-001',
            unit: 'Rim',
            quantity: 8,
          ),
        ],
      ),
      isNotNull,
    );

    final created = container
        .read(purchaseOrderDetailProvider('po-0088'))
        .value!;
    expect(created.vendor, 'PT Uji Coba');
    expect(container.read(purchaseOrdersProvider).value, hasLength(4));

    final updated = PurchaseOrder(
      id: created.id,
      number: created.number,
      vendor: 'PT Vendor Diperbarui',
      orderDate: created.orderDate,
      deliveryDate: created.deliveryDate,
      status: PurchaseOrderStatus.completed,
      createdAt: created.createdAt,
      items: const [
        PurchaseOrderItem(
          lineNumber: 10,
          productId: 'atk-021',
          productName: 'Map ordner A4',
          productCode: 'ATK-021',
          unit: 'Pcs',
          quantity: 6,
        ),
      ],
    );
    await notifier.updateOrder(updated);

    final stored = container
        .read(purchaseOrderDetailProvider('po-0088'))
        .value!;
    expect(stored.vendor, 'PT Vendor Diperbarui');
    expect(stored.status, PurchaseOrderStatus.completed);
    expect(stored.items.single.productName, 'Map ordner A4');
    expect(container.read(purchaseOrdersProvider).value, hasLength(4));

    await notifier.deleteOrder('po-0088');
    expect(container.read(purchaseOrdersProvider).value, hasLength(3));
    expect(
      container.read(purchaseOrderDetailProvider('po-0088')).value,
      isNull,
    );
  });
}
