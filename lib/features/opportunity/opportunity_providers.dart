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
  return SqliteOpportunityRepository(
    database: ref.watch(appDatabaseProvider),
  );
});

final opportunityHistoryProvider = FutureProvider<List<Opportunity>>(
  (ref) => ref.watch(opportunityRepositoryProvider).history(),
);

final opportunityDetailProvider = FutureProvider.family<Opportunity?, String>(
  (ref, id) => ref.watch(opportunityRepositoryProvider).detail(id),
);

final opportunityTasksProvider =
    FutureProvider.family<List<OpportunityTask>, String>(
      (ref, opportunityId) =>
          ref.watch(opportunityRepositoryProvider).tasksFor(opportunityId),
    );

final opportunityPartnersProvider = FutureProvider<List<Partner>>(
  (ref) => ref.watch(opportunityRepositoryProvider).partners(),
);

final opportunityContactsProvider = FutureProvider<List<Contact>>(
  (ref) => ref.watch(opportunityRepositoryProvider).contacts(),
);
