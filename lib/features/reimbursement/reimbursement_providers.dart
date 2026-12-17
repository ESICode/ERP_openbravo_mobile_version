import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../auth/presentation/state/auth_controller.dart';
import '../medical_claim/domain/entities/medical_claim.dart';
import '../medical_claim/presentation/state/claim_history_filter.dart';
import 'data/reimbursement_claim_repository.dart';
import 'domain/entities/reimbursement_claim.dart';

/// Month and status filters for the employee's reimbursement history.
final reimbursementFilterProvider =
    NotifierProvider<ClaimHistoryFilterController, ClaimHistoryFilter>(
      ClaimHistoryFilterController.new,
    );

final reimbursementClaimRepositoryProvider =
    Provider<ReimbursementClaimRepository>((ref) {
      // Rebuild when the account changes so each account reads its own database.
      ref.watch(currentSessionProvider.select((session) => session?.userId));
      return ReimbursementClaimRepository(
        database: ref.watch(appDatabaseProvider),
      );
    });

/// Encrypted local reimbursement claims, newest first.
final reimbursementClaimsProvider =
    AsyncNotifierProvider<
      ReimbursementClaimsController,
      List<ReimbursementClaim>
    >(ReimbursementClaimsController.new);

class ReimbursementClaimsController
    extends AsyncNotifier<List<ReimbursementClaim>> {
  @override
  Future<List<ReimbursementClaim>> build() {
    return ref.watch(reimbursementClaimRepositoryProvider).all();
  }

  Future<ReimbursementClaim> add({
    required String title,
    required int amount,
    required String description,
    required String employeeName,
    required String employeePosition,
    String attachmentName = '',
    bool attachmentIsPdf = true,
  }) async {
    final claim = await ref
        .read(reimbursementClaimRepositoryProvider)
        .add(
          title: title,
          amount: amount,
          description: description,
          employeeName: employeeName,
          employeePosition: employeePosition,
          attachmentName: attachmentName,
          attachmentIsPdf: attachmentIsPdf,
        );

    state = AsyncData([
      claim,
      ...(state.value ?? const <ReimbursementClaim>[]),
    ]);
    return claim;
  }

  Future<void> decide(
    String id, {
    required bool approve,
    String note = '',
  }) async {
    await ref
        .read(reimbursementClaimRepositoryProvider)
        .decide(id, approve: approve, note: note);

    final current = state.value ?? const <ReimbursementClaim>[];
    state = AsyncData([
      for (final claim in current)
        if (claim.id == id)
          claim.copyWith(
            status: approve
                ? MedicalClaimStatus.approved
                : MedicalClaimStatus.rejected,
            hrNote: note,
          )
        else
          claim,
    ]);
  }
}
