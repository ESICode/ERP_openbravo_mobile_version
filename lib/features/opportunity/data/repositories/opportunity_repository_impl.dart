import '../../domain/entities/contact.dart';
import '../../domain/entities/opportunity.dart';
import '../../domain/entities/partner.dart';
import '../../domain/repositories/opportunity_repository.dart';
import '../opportunity_fixtures.dart';

/// In-memory opportunity store seeded from [OpportunityFixtures].
///
/// Rows saved from the forms stay for the rest of the session, so the history
/// and the pickers show them immediately; nothing is persisted across restarts.
class InMemoryOpportunityRepository implements OpportunityRepository {
  InMemoryOpportunityRepository({
    List<Opportunity>? opportunities,
    List<Partner>? partners,
    List<Contact>? contacts,
  }) : _opportunities = List.of(
         opportunities ?? OpportunityFixtures.opportunities,
       ),
       _partners = List.of(partners ?? OpportunityFixtures.partners),
       _contacts = List.of(contacts ?? OpportunityFixtures.contacts);

  final List<Opportunity> _opportunities;
  final List<Partner> _partners;
  final List<Contact> _contacts;

  /// Document numbers start at 000029347, as in the mock, and count up.
  static const int _documentBase = 29341;

  @override
  Future<List<Opportunity>> history() async {
    final rows = List<Opportunity>.of(_opportunities)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List.unmodifiable(rows);
  }

  @override
  Future<List<Partner>> partners() async => List.unmodifiable(_partners);

  @override
  Future<List<Contact>> contacts() async => List.unmodifiable(_contacts);

  @override
  Future<void> saveOpportunity(Opportunity opportunity) async {
    _opportunities.add(opportunity);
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
  String nextDocumentNumber() =>
      (_documentBase + _opportunities.length).toString().padLeft(9, '0');

  @override
  String nextCode() {
    var highest = 0;
    for (final item in _opportunities) {
      final digits = int.tryParse(item.code.split('-').last);
      if (digits != null && digits > highest) highest = digits;
    }
    return 'PLG-${(highest + 1).toString().padLeft(4, '0')}';
  }
}
