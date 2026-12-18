import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../auth/presentation/state/auth_controller.dart';
import 'data/repositories/sqlite_opportunity_repository.dart';
import 'domain/entities/contact.dart';
import 'domain/entities/opportunity.dart';
import 'domain/entities/opportunity_task.dart';
import 'domain/entities/partner.dart';
import 'domain/repositories/opportunity_repository.dart';

/// Single encrypted on-device store shared by the history list and the forms.
final opportunityRepositoryProvider = Provider<OpportunityRepository>((ref) {
  // Rebuild when the account changes so each account reads its own database.
  ref.watch(currentSessionProvider.select((session) => session?.userId));
  return SqliteOpportunityRepository(database: ref.watch(appDatabaseProvider));
});

/// Opportunities with in-memory write-through.
///
/// The list is read from SQLite once when the provider is first built. Every
/// create, edit and delete updates the state directly after the repository
/// write, so the screens never reload the database or flash a spinner.
final opportunityHistoryProvider =
    AsyncNotifierProvider<OpportunityHistoryController, List<Opportunity>>(
      OpportunityHistoryController.new,
    );

class OpportunityHistoryController extends AsyncNotifier<List<Opportunity>> {
  Future<List<Opportunity>>? _loaded;

  @override
  Future<List<Opportunity>> build() {
    final future = ref.watch(opportunityRepositoryProvider).history();
    _loaded = future;
    return future;
  }

  Future<List<Opportunity>> _current() async {
    final value = state.value;
    if (value != null) return value;
    try {
      return await (_loaded ?? Future.value(const <Opportunity>[]));
    } on Object {
      return const <Opportunity>[];
    }
  }

  Future<void> saveOpportunity(Opportunity opportunity) async {
    await ref.read(opportunityRepositoryProvider).saveOpportunity(opportunity);
    final current = await _current();
    state = AsyncData([
      opportunity,
      for (final row in current)
        if (row.id != opportunity.id) row,
    ]);
  }

  Future<void> updateOpportunity(Opportunity opportunity) async {
    await ref
        .read(opportunityRepositoryProvider)
        .updateOpportunity(opportunity);
    final current = await _current();
    state = AsyncData([
      for (final row in current)
        if (row.id == opportunity.id) opportunity else row,
    ]);
  }

  Future<void> deleteOpportunity(String id) async {
    await ref.read(opportunityRepositoryProvider).deleteOpportunity(id);
    final current = await _current();
    state = AsyncData([
      for (final row in current)
        if (row.id != id) row,
    ]);
  }
}

/// The detail is derived from the in-memory history so edits and deletes
/// propagate without another database read.
final opportunityDetailProvider =
    Provider.family<AsyncValue<Opportunity?>, String>((ref, id) {
      final history = ref.watch(opportunityHistoryProvider);
      return history.whenData((rows) {
        for (final row in rows) {
          if (row.id == id) return row;
        }
        return null;
      });
    });

/// Tasks filed under one opportunity, newest first, with write-through
/// updates so completing, editing or deleting a task never reloads SQLite.
final opportunityTasksProvider =
    AsyncNotifierProvider.family<
      OpportunityTasksController,
      List<OpportunityTask>,
      String
    >(OpportunityTasksController.new);

class OpportunityTasksController extends AsyncNotifier<List<OpportunityTask>> {
  OpportunityTasksController(this.opportunityId);

  final String opportunityId;
  Future<List<OpportunityTask>>? _loaded;

  @override
  Future<List<OpportunityTask>> build() {
    final future = ref
        .watch(opportunityRepositoryProvider)
        .tasksFor(opportunityId);
    _loaded = future;
    return future;
  }

  Future<List<OpportunityTask>> _current() async {
    final value = state.value;
    if (value != null) return value;
    try {
      return await (_loaded ?? Future.value(const <OpportunityTask>[]));
    } on Object {
      return const <OpportunityTask>[];
    }
  }

  Future<void> saveTask(OpportunityTask task) async {
    await ref.read(opportunityRepositoryProvider).saveTask(task);
    final current = await _current();
    state = AsyncData([
      task,
      for (final row in current)
        if (row.id != task.id) row,
    ]);
  }

  Future<void> updateTask(OpportunityTask task) async {
    await ref.read(opportunityRepositoryProvider).updateTask(task);
    final current = await _current();
    final exists = current.any((row) => row.id == task.id);
    state = AsyncData([
      if (!exists) task,
      for (final row in current)
        if (row.id == task.id) task else row,
    ]);
  }

  Future<void> deleteTask(OpportunityTask task) async {
    await ref.read(opportunityRepositoryProvider).deleteTask(task.id);
    final current = await _current();
    state = AsyncData([
      for (final row in current)
        if (row.id != task.id) row,
    ]);
  }

  /// Removes a task from this opportunity's cached list after it was moved to
  /// another opportunity by the repository update.
  void removeTaskFromState(String taskId) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData([
      for (final row in current)
        if (row.id != taskId) row,
    ]);
  }

  /// Drops every cached task after the parent opportunity is deleted.
  void clearForDeletedOpportunity() {
    if (state.hasValue) state = const AsyncData([]);
  }
}

final opportunityPartnersProvider =
    AsyncNotifierProvider<OpportunityPartnersController, List<Partner>>(
      OpportunityPartnersController.new,
    );

class OpportunityPartnersController extends AsyncNotifier<List<Partner>> {
  Future<List<Partner>>? _loaded;

  @override
  Future<List<Partner>> build() {
    final future = ref.watch(opportunityRepositoryProvider).partners();
    _loaded = future;
    return future;
  }

  Future<List<Partner>> _current() async {
    final value = state.value;
    if (value != null) return value;
    try {
      return await (_loaded ?? Future.value(const <Partner>[]));
    } on Object {
      return const <Partner>[];
    }
  }

  Future<Partner> add(Partner partner) async {
    await ref.read(opportunityRepositoryProvider).savePartner(partner);
    final current = await _current();
    if (!current.any((row) => row.id == partner.id)) {
      state = AsyncData([...current, partner]);
    }
    return partner;
  }
}

final opportunityContactsProvider =
    AsyncNotifierProvider<OpportunityContactsController, List<Contact>>(
      OpportunityContactsController.new,
    );

class OpportunityContactsController extends AsyncNotifier<List<Contact>> {
  Future<List<Contact>>? _loaded;

  @override
  Future<List<Contact>> build() {
    final future = ref.watch(opportunityRepositoryProvider).contacts();
    _loaded = future;
    return future;
  }

  Future<List<Contact>> _current() async {
    final value = state.value;
    if (value != null) return value;
    try {
      return await (_loaded ?? Future.value(const <Contact>[]));
    } on Object {
      return const <Contact>[];
    }
  }

  Future<Contact> add(Contact contact) async {
    await ref.read(opportunityRepositoryProvider).saveContact(contact);
    final current = await _current();
    if (!current.any((row) => row.id == contact.id)) {
      state = AsyncData([...current, contact]);
    }
    return contact;
  }
}
