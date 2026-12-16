import '../entities/contact.dart';
import '../entities/opportunity.dart';
import '../entities/opportunity_task.dart';
import '../entities/partner.dart';

/// Storage for the opportunity screens.
///
/// No middleware endpoint serves these yet, so the only implementation keeps
/// the rows in memory. Swapping it for an HTTP datasource is the one change the
/// pages need when `/api/opportunity` exists.
abstract interface class OpportunityRepository {
  /// Opportunities for the signed-in user, newest first.
  Future<List<Opportunity>> history();

  /// One opportunity by id, or null when it no longer exists.
  Future<Opportunity?> detail(String id);

  /// Customers offered by the "Pelanggan" picker.
  Future<List<Partner>> partners();

  /// Contacts offered by the "Kontak" picker.
  Future<List<Contact>> contacts();

  /// Tasks filed under one opportunity, oldest first.
  Future<List<OpportunityTask>> tasksFor(String opportunityId);

  Future<void> saveOpportunity(Opportunity opportunity);

  Future<void> savePartner(Partner partner);

  Future<void> saveContact(Contact contact);

  Future<void> saveTask(OpportunityTask task);

  Future<void> updateTask(OpportunityTask task);

  Future<void> deleteTask(String taskId);

  /// Next document number for the draft form, e.g. `000029347`.
  String nextDocumentNumber();

  /// Next document number for a task, e.g. `000029348`.
  String nextTaskDocumentNumber();

  /// Next business code for a saved opportunity, e.g. `PLG-0013`.
  String nextCode();
}
