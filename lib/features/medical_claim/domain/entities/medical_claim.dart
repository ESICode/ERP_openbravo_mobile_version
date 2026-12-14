import 'dart:typed_data';

import '../../../../core/l10n/app_strings.dart';

/// Lifecycle of one medical claim.
enum MedicalClaimStatus { pending, inReview, approved, rejected }

extension MedicalClaimStatusX on MedicalClaimStatus {
  String get label => switch (this) {
    MedicalClaimStatus.pending => AppStrings.medicalClaimStatusPending,
    MedicalClaimStatus.inReview => AppStrings.medicalClaimStatusInReview,
    MedicalClaimStatus.approved => AppStrings.medicalClaimStatusApproved,
    MedicalClaimStatus.rejected => AppStrings.medicalClaimStatusRejected,
  };

  bool get isWaiting =>
      this == MedicalClaimStatus.pending || this == MedicalClaimStatus.inReview;
}

/// Treatment type chosen on the claim form.
enum MedicalClaimType { outpatient, inpatient }

extension MedicalClaimTypeX on MedicalClaimType {
  String get label => switch (this) {
    MedicalClaimType.outpatient => AppStrings.medicalClaimTypeOutpatient,
    MedicalClaimType.inpatient => AppStrings.medicalClaimTypeInpatient,
  };
}

/// State of one row in the employee's approval timeline.
enum MedicalClaimStepState { done, current, waiting, rejected }

class MedicalClaimStep {
  const MedicalClaimStep({
    required this.title,
    required this.subtitle,
    required this.state,
  });

  final String title;
  final String subtitle;
  final MedicalClaimStepState state;
}

/// A supporting document picked for a claim.
class MedicalClaimAttachment {
  const MedicalClaimAttachment({
    required this.name,
    required this.mimeType,
    required this.sizeBytes,
    this.bytes,
    this.path,
  });

  final String name;
  final String mimeType;
  final int sizeBytes;
  final Uint8List? bytes;
  final String? path;

  bool get isPdf =>
      mimeType == 'application/pdf' || name.toLowerCase().endsWith('.pdf');
}

/// One medical reimbursement claim.
///
/// There is no medical-claim endpoint yet, so the pages read the local
/// fixtures and the provider keeps submitted/decided rows in memory. The shape
/// is intentionally close to the other request entities so a repository can
/// replace it later without changing the widgets.
class MedicalClaim {
  const MedicalClaim({
    required this.id,
    required this.employeeName,
    required this.employeePosition,
    required this.type,
    required this.facility,
    required this.amount,
    required this.description,
    required this.submittedAt,
    required this.status,
    this.attachmentName = '',
    this.attachmentIsPdf = true,
    this.hrNote = '',
    this.isOwn = true,
  });

  final String id;
  final String employeeName;
  final String employeePosition;
  final MedicalClaimType type;
  final String facility;
  final int amount;
  final String description;
  final DateTime submittedAt;
  final MedicalClaimStatus status;
  final String attachmentName;
  final bool attachmentIsPdf;
  final String hrNote;

  /// True for the signed-in employee's own claims, false for approver rows.
  final bool isOwn;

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

  MedicalClaim copyWith({MedicalClaimStatus? status, String? hrNote}) {
    return MedicalClaim(
      id: id,
      employeeName: employeeName,
      employeePosition: employeePosition,
      type: type,
      facility: facility,
      amount: amount,
      description: description,
      submittedAt: submittedAt,
      status: status ?? this.status,
      attachmentName: attachmentName,
      attachmentIsPdf: attachmentIsPdf,
      hrNote: hrNote ?? this.hrNote,
      isOwn: isOwn,
    );
  }
}
