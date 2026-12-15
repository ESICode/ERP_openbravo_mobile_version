import '../entities/contact.dart';
import '../entities/opportunity.dart';
import '../entities/partner.dart';

/// Storage for the opportunity screens.
///
/// No middleware endpoint serves these yet, so the only implementation keeps
/// the rows in memory. Swapping it for an HTTP datasource is the one change the
/// pages need when `/api/opportunity` exists.
abstract interface class OpportunityRepository {
  /// Opportunities for the signed-in user, newest first.
  Future<List<Opportunity>> history();

  /// Customers offered by the "Pelanggan" picker.
  Future<List<Partner>> partners();

  /// Contacts offered by the "Kontak" picker.
  Future<List<Contact>> contacts();

  Future<void> saveOpportunity(Opportunity opportunity);

  Future<void> savePartner(Partner partner);

  Future<void> saveContact(Contact contact);

  /// Next document number for the draft form, e.g. `000029347`.
  String nextDocumentNumber();

  /// Next business code for a saved opportunity, e.g. `PLG-0013`.
  String nextCode();
}
