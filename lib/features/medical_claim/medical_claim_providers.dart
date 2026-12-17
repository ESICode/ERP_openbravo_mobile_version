import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../auth/presentation/state/auth_controller.dart';
import 'data/medical_claim_repository.dart';
import 'domain/entities/medical_claim.dart';
import 'presentation/state/claim_history_filter.dart';

/// Remaining medical balance shown above the employee history.
///
/// No balance endpoint exists yet; keep the reference value until it does.
final medicalClaimBalanceProvider = Provider<int>((ref) => 6760000);

/// Month and status filters for the employee's own claim history.
final medicalClaimFilterProvider =
    NotifierProvider<ClaimHistoryFilterController, ClaimHistoryFilter>(
      ClaimHistoryFilterController.new,
    );

final medicalClaimRepositoryProvider = Provider<MedicalClaimRepository>((ref) {
  // Rebuild when the account changes so each account reads its own database.
  ref.watch(currentSessionProvider.select((session) => session?.userId));
  return MedicalClaimRepository(database: ref.watch(appDatabaseProvider));
});

/// Encrypted local medical claims, newest first.
final medicalClaimsProvider =
    AsyncNotifierProvider<MedicalClaimsController, List<MedicalClaim>>(
      MedicalClaimsController.new,
    );

class MedicalClaimsController extends AsyncNotifier<List<MedicalClaim>> {
  @override
  Future<List<MedicalClaim>> build() {
    return ref.watch(medicalClaimRepositoryProvider).all();
  }

  /// Adds a new pending claim owned by the signed-in employee.
  Future<MedicalClaim> add({
    required MedicalClaimType type,
    required String facility,
    required int amount,
    required String description,
    required String employeeName,
    required String employeePosition,
    String attachmentName = '',
    bool attachmentIsPdf = true,
  }) async {
    final claim = await ref
        .read(medicalClaimRepositoryProvider)
        .add(
          type: type,
          facility: facility,
          amount: amount,
          description: description,
          employeeName: employeeName,
          employeePosition: employeePosition,
          attachmentName: attachmentName,
          attachmentIsPdf: attachmentIsPdf,
        );

    state = AsyncData([claim, ...(state.value ?? const <MedicalClaim>[])]);
    return claim;
  }

  /// Records an approver decision on one waiting claim.
  Future<void> decide(
    String id, {
    required bool approve,
    String note = '',
  }) async {
    await ref
        .read(medicalClaimRepositoryProvider)
        .decide(id, approve: approve, note: note);

    final current = state.value ?? const <MedicalClaim>[];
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
