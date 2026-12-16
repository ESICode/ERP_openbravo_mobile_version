import '../../domain/entities/contact.dart';
import '../../domain/entities/opportunity.dart';
import '../../domain/entities/opportunity_task.dart';
import '../../domain/entities/partner.dart';
import '../../domain/repositories/opportunity_repository.dart';
import '../opportunity_fixtures.dart';

/// In-memory opportunity store seeded from [OpportunityFixtures].
///
/// Rows saved from the forms stay in the repository for tests and immediate
/// UI updates; production persists them in encrypted SQLite through
/// `SqliteOpportunityRepository`.
class InMemoryOpportunityRepository implements OpportunityRepository {
  InMemoryOpportunityRepository({
    List<Opportunity>? opportunities,
    List<Partner>? partners,
    List<Contact>? contacts,
    List<OpportunityTask>? tasks,
  }) : _opportunities = List.of(
         opportunities ?? OpportunityFixtures.opportunities,
       ),
       _partners = List.of(partners ?? OpportunityFixtures.partners),
       _contacts = List.of(contacts ?? OpportunityFixtures.contacts),
       _tasks = List.of(tasks ?? OpportunityFixtures.tasks);

  final List<Opportunity> _opportunities;
  final List<Partner> _partners;
  final List<Contact> _contacts;
  final List<OpportunityTask> _tasks;

  /// Document numbers start at 000029347, as in the mock, and count up.
  static const int _documentBase = 29341;

  @override
  Future<List<Opportunity>> history() async {
    final rows = List<Opportunity>.of(_opportunities)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List.unmodifiable(rows);
  }

  @override
  Future<Opportunity?> detail(String id) async {
    for (final item in _opportunities) {
      if (item.id == id) return item;
    }
    return null;
  }

  @override
  Future<List<Partner>> partners() async => List.unmodifiable(_partners);

  @override
  Future<List<Contact>> contacts() async => List.unmodifiable(_contacts);

  @override
  Future<List<OpportunityTask>> tasksFor(String opportunityId) async {
    final rows = [
      for (final task in _tasks)
        if (task.opportunityId == opportunityId) task,
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List.unmodifiable(rows);
  }

  @override
  Future<void> saveOpportunity(Opportunity opportunity) async {
    _opportunities.add(opportunity);
  }

  @override
  Future<void> updateOpportunity(Opportunity opportunity) async {
    final index = _opportunities.indexWhere(
      (item) => item.id == opportunity.id,
    );
    if (index >= 0) {
      _opportunities[index] = opportunity;
    } else {
      _opportunities.add(opportunity);
    }
  }

  @override
  Future<void> deleteOpportunity(String opportunityId) async {
    _opportunities.removeWhere((item) => item.id == opportunityId);
    _tasks.removeWhere((task) => task.opportunityId == opportunityId);
  }

  @override
  Future<void> savePartner(Partner partner) async {
    _partners.add(partner);
  }

  @override
  Future<void> saveContact(Contact contact) async {
    _contacts.add(contact);
  }

  @override
  Future<void> saveTask(OpportunityTask task) async {
    _tasks.add(task);
  }

  @override
  Future<void> updateTask(OpportunityTask task) async {
    final index = _tasks.indexWhere((item) => item.id == task.id);
    if (index >= 0) {
      _tasks[index] = task;
    } else {
      _tasks.add(task);
    }
  }

  @override
  Future<void> deleteTask(String taskId) async {
    _tasks.removeWhere((task) => task.id == taskId);
  }

  @override
  Future<String> nextDocumentNumber() async =>
      (_documentBase + _opportunities.length).toString().padLeft(9, '0');

  @override
  Future<String> nextTaskDocumentNumber() async {
    var highest = _documentBase;
    for (final task in _tasks) {
      final digits = int.tryParse(task.documentNumber);
      if (digits != null && digits > highest) highest = digits;
    }
    return (highest + 1).toString().padLeft(9, '0');
  }

  @override
  Future<String> nextCode() async {
    var highest = 0;
    for (final item in _opportunities) {
      final digits = int.tryParse(item.code.split('-').last);
      if (digits != null && digits > highest) highest = digits;
    }
    return 'PLG-${(highest + 1).toString().padLeft(4, '0')}';
  }
}
