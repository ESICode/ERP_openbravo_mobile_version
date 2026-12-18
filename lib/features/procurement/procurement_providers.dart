import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../auth/presentation/state/auth_controller.dart';
import 'data/repositories/sqlite_procurement_repository.dart';
import 'domain/entities/purchase_order.dart';
import 'domain/entities/purchase_request.dart';
import 'domain/repositories/procurement_repository.dart';

/// Single encrypted on-device store shared by the procurement screens.
final procurementRepositoryProvider = Provider<ProcurementRepository>((ref) {
  // Rebuild when the account changes so each account reads its own database.
  ref.watch(currentSessionProvider.select((session) => session?.userId));
  return SqliteProcurementRepository(database: ref.watch(appDatabaseProvider));
});

/// Product master offered by the "Pilih Produk" page.
final purchaseProductsProvider = FutureProvider<List<PurchaseProduct>>(
  (ref) => ref.watch(procurementRepositoryProvider).products(),
);

final purchaseRequestsProvider =
    AsyncNotifierProvider<PurchaseRequestsController, List<PurchaseRequest>>(
      PurchaseRequestsController.new,
    );

/// Encrypted local purchase requests with in-memory write-through.
///
/// Mutations update the controller state directly after the repository write,
/// so the list and detail pages react immediately without re-reading SQLite.
class PurchaseRequestsController extends AsyncNotifier<List<PurchaseRequest>> {
  @override
  Future<List<PurchaseRequest>> build() {
    return ref.watch(procurementRepositoryProvider).requests();
  }

  Future<String> nextNumber() async {
    final current = state.value;
    if (current != null) {
      final pattern = RegExp(r'PR-(\d+)');
      var highest = 0;
      for (final request in current) {
        final match = pattern.firstMatch(request.number);
        final value = int.tryParse(match?.group(1) ?? '');
        if (value != null && value > highest) highest = value;
      }
      return 'PR-${(highest + 1).toString().padLeft(4, '0')}';
    }
    return ref.read(procurementRepositoryProvider).nextRequestNumber();
  }

  Future<PurchaseRequest> create(PurchaseRequestInput input) async {
    final created = await ref
        .read(procurementRepositoryProvider)
        .createRequest(input);
    final current = state.value ?? const <PurchaseRequest>[];
    state = AsyncData([created, ...current]);
    return created;
  }

  Future<PurchaseRequest> updateRequest(
    String id,
    PurchaseRequestInput input,
  ) async {
    await ref.read(procurementRepositoryProvider).updateRequest(id, input);
    final current = state.value ?? const <PurchaseRequest>[];
    final normalizedDate = DateTime(
      input.neededDate.year,
      input.neededDate.month,
      input.neededDate.day,
    );
    PurchaseRequest? updated;
    final next = <PurchaseRequest>[
      for (final request in current)
        if (request.id == id)
          updated = PurchaseRequest(
            id: request.id,
            number: request.number,
            title: input.title,
            requester: input.requester,
            description: input.description,
            neededDate: normalizedDate,
            status: request.status,
            createdAt: request.createdAt,
            items: List.unmodifiable(input.items),
          )
        else
          request,
    ];
    if (updated == null) {
      final reloaded = await ref
          .read(procurementRepositoryProvider)
          .requestDetail(id);
      if (reloaded == null) {
        throw StateError('Purchase request $id not found');
      }
      updated = reloaded;
      next.add(reloaded);
    }
    state = AsyncData(next);
    return updated;
  }

  Future<void> delete(String id) async {
    await ref.read(procurementRepositoryProvider).deleteRequest(id);
    final current = state.value ?? const <PurchaseRequest>[];
    state = AsyncData([
      for (final request in current)
        if (request.id != id) request,
    ]);
  }
}

/// Detail derived from the loaded list, so edits and deletes stay in sync.
final purchaseRequestDetailProvider =
    Provider.family<AsyncValue<PurchaseRequest?>, String>((ref, id) {
      final requests = ref.watch(purchaseRequestsProvider);
      return requests.whenData((rows) {
        for (final request in rows) {
          if (request.id == id) return request;
        }
        return null;
      });
    });

final purchaseOrdersProvider =
    AsyncNotifierProvider<PurchaseOrdersController, List<PurchaseOrder>>(
      PurchaseOrdersController.new,
    );

/// Read-only purchase orders managed by ESI ERP.
///
/// The mock has no create/edit/delete controls, but the controller and
/// repository keep write-through CRUD ready for a future backend or UI.
class PurchaseOrdersController extends AsyncNotifier<List<PurchaseOrder>> {
  @override
  Future<List<PurchaseOrder>> build() {
    return ref.watch(procurementRepositoryProvider).orders();
  }

  Future<PurchaseOrder> createOrder({
    required String vendor,
    required DateTime orderDate,
    required DateTime deliveryDate,
    required PurchaseOrderStatus status,
    required List<PurchaseOrderItem> items,
  }) async {
    final created = await ref
        .read(procurementRepositoryProvider)
        .createOrder(
          vendor: vendor,
          orderDate: orderDate,
          deliveryDate: deliveryDate,
          status: status,
          items: items,
        );
    final current = state.value ?? const <PurchaseOrder>[];
    state = AsyncData([created, ...current]);
    return created;
  }

  Future<void> updateOrder(PurchaseOrder order) async {
    await ref.read(procurementRepositoryProvider).updateOrder(order);
    final current = state.value ?? const <PurchaseOrder>[];
    state = AsyncData([
      for (final item in current)
        if (item.id == order.id) order else item,
    ]);
  }

  Future<void> deleteOrder(String id) async {
    await ref.read(procurementRepositoryProvider).deleteOrder(id);
    final current = state.value ?? const <PurchaseOrder>[];
    state = AsyncData([
      for (final order in current)
        if (order.id != id) order,
    ]);
  }
}

final purchaseOrderDetailProvider =
    Provider.family<AsyncValue<PurchaseOrder?>, String>((ref, id) {
      final orders = ref.watch(purchaseOrdersProvider);
      return orders.whenData((rows) {
        for (final order in rows) {
          if (order.id == id) return order;
        }
        return null;
      });
    });
