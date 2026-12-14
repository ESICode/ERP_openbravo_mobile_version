import '../../../../core/l10n/app_strings.dart';
import '../../../medical_claim/domain/entities/medical_claim.dart';

/// One local reimbursement claim.
///
/// The module mirrors the medical-claim flow (local SQLite, approval in the
/// Persetujuan hub) but has its own fields: a title instead of a treatment type
/// and no facility. The status/steps reuse the shared claim vocabulary so both
/// modules render the same approval timeline.
class ReimbursementClaim {
  const ReimbursementClaim({
    required this.id,
    required this.employeeName,
    required this.employeePosition,
    required this.title,
    required this.amount,
    required this.description,
    required this.submittedAt,
    required this.status,
    this.attachmentName = '',
    this.attachmentIsPdf = true,
    this.hrNote = '',
  });

  final String id;
  final String employeeName;
  final String employeePosition;
  final String title;
  final int amount;
  final String description;
  final DateTime submittedAt;
  final MedicalClaimStatus status;
  final String attachmentName;
  final bool attachmentIsPdf;
  final String hrNote;

  bool get hasAttachment => attachmentName.trim().isNotEmpty;

  bool get canDecide => status.isWaiting;

  List<MedicalClaimStep> get steps {
    final submitted = MedicalClaimStep(
      title: AppStrings.medicalClaimStepSubmitted,
      subtitle: AppStrings.formatDate(submittedAt),
      state: MedicalClaimStepState.done,
    );

    final verification = switch (status) {
      MedicalClaimStatus.pending => const MedicalClaimStep(
        title: AppStrings.medicalClaimStepVerification,
        subtitle: AppStrings.medicalClaimStepWaiting,
        state: MedicalClaimStepState.waiting,
      ),
      MedicalClaimStatus.inReview => const MedicalClaimStep(
        title: AppStrings.medicalClaimStepVerification,
        subtitle: AppStrings.medicalClaimStepInReview,
        state: MedicalClaimStepState.current,
      ),
      MedicalClaimStatus.approved => const MedicalClaimStep(
        title: AppStrings.medicalClaimStepVerification,
        subtitle: AppStrings.medicalClaimStepApproved,
        state: MedicalClaimStepState.done,
      ),
      MedicalClaimStatus.rejected => const MedicalClaimStep(
        title: AppStrings.medicalClaimStepVerification,
        subtitle: AppStrings.medicalClaimStepRejected,
        state: MedicalClaimStepState.rejected,
      ),
    };

    final payment = switch (status) {
      MedicalClaimStatus.approved => const MedicalClaimStep(
        title: AppStrings.medicalClaimStepPayment,
        subtitle: AppStrings.medicalClaimStepCompleted,
        state: MedicalClaimStepState.done,
      ),
      MedicalClaimStatus.rejected => const MedicalClaimStep(
        title: AppStrings.medicalClaimStepPayment,
        subtitle: AppStrings.medicalClaimStepNotContinued,
        state: MedicalClaimStepState.waiting,
      ),
      _ => const MedicalClaimStep(
        title: AppStrings.medicalClaimStepPayment,
        subtitle: AppStrings.medicalClaimStepWaiting,
        state: MedicalClaimStepState.waiting,
      ),
    };

    return [submitted, verification, payment];
  }

  ReimbursementClaim copyWith({MedicalClaimStatus? status, String? hrNote}) {
    return ReimbursementClaim(
      id: id,
      employeeName: employeeName,
      employeePosition: employeePosition,
      title: title,
      amount: amount,
      description: description,
      submittedAt: submittedAt,
      status: status ?? this.status,
      attachmentName: attachmentName,
      attachmentIsPdf: attachmentIsPdf,
      hrNote: hrNote ?? this.hrNote,
    );
  }
}
