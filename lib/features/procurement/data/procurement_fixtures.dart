import '../domain/entities/purchase_order.dart';
import '../domain/entities/purchase_request.dart';

/// Sample procurement rows matching the Purchase Request and Purchase Order
/// mocks.
///
/// There is no procurement endpoint yet, so these stand in for the middleware
/// response. They are inserted once per account; after that the encrypted
/// database is the source of truth.
abstract final class ProcurementFixtures {
  static const List<PurchaseProduct> products = [
    PurchaseProduct(
      id: 'atk-001',
      code: 'ATK-001',
      name: 'Kertas A4 80 gsm',
      unit: 'Rim',
    ),
    PurchaseProduct(
      id: 'atk-012',
      code: 'ATK-012',
      name: 'Spidol papan tulis hitam',
      unit: 'Pcs',
    ),
    PurchaseProduct(
      id: 'it-024',
      code: 'IT-024',
      name: 'Toner printer 85A',
      unit: 'Pcs',
    ),
    PurchaseProduct(
      id: 'atk-021',
      code: 'ATK-021',
      name: 'Map ordner A4',
      unit: 'Pcs',
    ),
    PurchaseProduct(
      id: 'atk-018',
      code: 'ATK-018',
      name: 'Buku catatan A5',
      unit: 'Pcs',
    ),
    PurchaseProduct(
      id: 'atk-032',
      code: 'ATK-032',
      name: 'Stapler No. 10',
      unit: 'Pcs',
    ),
  ];

  static final List<PurchaseRequest> requests = [
    PurchaseRequest(
      id: 'pr-0024',
      number: 'PR-0024',
      title: 'Perlengkapan ruang rapat',
      requester: 'Nadia Putri',
      description: 'Pengadaan perlengkapan untuk ruang rapat lantai 2.',
      neededDate: DateTime(2026, 12, 22),
      status: PurchaseRequestStatus.draft,
      createdAt: DateTime(2026, 12, 16, 9),
      items: const [
        PurchaseRequestItem(
          productId: 'atk-001',
          productName: 'Kertas A4 80 gsm',
          productCode: 'ATK-001',
          unit: 'Rim',
          quantity: 10,
        ),
        PurchaseRequestItem(
          productId: 'atk-012',
          productName: 'Spidol papan tulis hitam',
          productCode: 'ATK-012',
          unit: 'Pcs',
          quantity: 6,
        ),
      ],
    ),
    PurchaseRequest(
      id: 'pr-0023',
      number: 'PR-0023',
      title: 'Stok kertas kantor',
      requester: 'Nadia Putri',
      description: 'Menambah stok kertas untuk kebutuhan kantor bulan ini.',
      neededDate: DateTime(2026, 12, 20),
      status: PurchaseRequestStatus.inProgress,
      createdAt: DateTime(2026, 12, 14, 9),
      items: const [
        PurchaseRequestItem(
          productId: 'atk-001',
          productName: 'Kertas A4 80 gsm',
          productCode: 'ATK-001',
          unit: 'Rim',
          quantity: 25,
        ),
      ],
    ),
    PurchaseRequest(
      id: 'pr-0022',
      number: 'PR-0022',
      title: 'Perlengkapan meja kerja',
      requester: 'Nadia Putri',
      description: 'Melengkapi perlengkapan meja kerja karyawan baru.',
      neededDate: DateTime(2026, 12, 15),
      status: PurchaseRequestStatus.completed,
      createdAt: DateTime(2026, 12, 12, 9),
      items: const [
        PurchaseRequestItem(
          productId: 'atk-021',
          productName: 'Map ordner A4',
          productCode: 'ATK-021',
          unit: 'Pcs',
          quantity: 12,
        ),
        PurchaseRequestItem(
          productId: 'atk-018',
          productName: 'Buku catatan A5',
          productCode: 'ATK-018',
          unit: 'Pcs',
          quantity: 20,
        ),
        PurchaseRequestItem(
          productId: 'atk-032',
          productName: 'Stapler No. 10',
          productCode: 'ATK-032',
          unit: 'Pcs',
          quantity: 5,
        ),
      ],
    ),
  ];

  static final List<PurchaseOrder> orders = [
    PurchaseOrder(
      id: 'po-0087',
      number: 'PO-0087',
      vendor: 'PT Mitra Perlengkapan',
      orderDate: DateTime(2026, 12, 17),
      deliveryDate: DateTime(2026, 12, 21),
      status: PurchaseOrderStatus.inProgress,
      createdAt: DateTime(2026, 12, 17, 9),
      items: const [
        PurchaseOrderItem(
          lineNumber: 10,
          productId: 'atk-001',
          productName: 'Kertas A4 80 gsm',
          productCode: 'ATK-001',
          unit: 'Rim',
          quantity: 20,
        ),
        PurchaseOrderItem(
          lineNumber: 20,
          productId: 'it-024',
          productName: 'Toner printer 85A',
          productCode: 'IT-024',
          unit: 'Pcs',
          quantity: 4,
        ),
      ],
    ),
    PurchaseOrder(
      id: 'po-0086',
      number: 'PO-0086',
      vendor: 'PT Sumber Kertas Nusantara',
      orderDate: DateTime(2026, 12, 15),
      deliveryDate: DateTime(2026, 12, 18),
      status: PurchaseOrderStatus.completed,
      createdAt: DateTime(2026, 12, 15, 9),
      items: const [
        PurchaseOrderItem(
          lineNumber: 10,
          productId: 'atk-001',
          productName: 'Kertas A4 80 gsm',
          productCode: 'ATK-001',
          unit: 'Rim',
          quantity: 30,
        ),
        PurchaseOrderItem(
          lineNumber: 20,
          productId: 'atk-021',
          productName: 'Map ordner A4',
          productCode: 'ATK-021',
          unit: 'Pcs',
          quantity: 12,
        ),
        PurchaseOrderItem(
          lineNumber: 30,
          productId: 'atk-018',
          productName: 'Buku catatan A5',
          productCode: 'ATK-018',
          unit: 'Pcs',
          quantity: 24,
        ),
      ],
    ),
    PurchaseOrder(
      id: 'po-0085',
      number: 'PO-0085',
      vendor: 'PT Sentosa Office Supply',
      orderDate: DateTime(2026, 12, 10),
      deliveryDate: DateTime(2026, 12, 16),
      status: PurchaseOrderStatus.cancelled,
      createdAt: DateTime(2026, 12, 10, 9),
      items: const [
        PurchaseOrderItem(
          lineNumber: 10,
          productId: 'atk-012',
          productName: 'Spidol papan tulis hitam',
          productCode: 'ATK-012',
          unit: 'Pcs',
          quantity: 10,
        ),
      ],
    ),
  ];
}
