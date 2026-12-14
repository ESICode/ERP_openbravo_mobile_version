import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/month_year_field.dart';
import '../../../profile/presentation/widgets/profile_form_card.dart';
import '../../domain/entities/medical_claim.dart';

/// Status pill shared by the cards and the detail amount box.
class MedicalClaimStatusPill extends StatelessWidget {
  const MedicalClaimStatusPill({required this.status, super.key});

  final MedicalClaimStatus status;

  @override
  Widget build(BuildContext context) {
    final (foreground, background) = switch (status) {
      MedicalClaimStatus.pending => (
        AppPalette.priorityMedium,
        AppPalette.priorityMediumSurface,
      ),
      MedicalClaimStatus.inReview => (
        const Color(0xFFB45309),
        const Color(0xFFFEF3C7),
      ),
      MedicalClaimStatus.approved => (
        AppPalette.success,
        AppPalette.successSurface,
      ),
      MedicalClaimStatus.rejected => (
        AppPalette.danger,
        AppPalette.dangerSurface,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: foreground,
        ),
      ),
    );
  }
}

/// Remaining medical balance with a show/hide control.
class MedicalClaimBalanceCard extends StatelessWidget {
  const MedicalClaimBalanceCard({
    required this.amount,
    required this.hidden,
    required this.onToggle,
    super.key,
  });

  final int amount;
  final bool hidden;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(17, 16, 17, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppPalette.cardBorder),
        boxShadow: AppPalette.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                AppStrings.medicalClaimBalanceTitle,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppPalette.ink,
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                onPressed: onToggle,
                tooltip: hidden
                    ? AppStrings.medicalClaimShowBalance
                    : AppStrings.medicalClaimHideBalance,
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                icon: Icon(
                  hidden
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 18,
                  color: AppPalette.muted,
                ),
              ),
              const Spacer(),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppPalette.infoSurface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.medical_services_rounded,
                  size: 18,
                  color: AppPalette.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            hidden
                ? AppStrings.medicalClaimBalanceHidden
                : AppStrings.formatRupiah(amount),
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w700,
              height: 1.1,
              letterSpacing: -0.5,
              color: AppPalette.ink,
            ),
          ),
        ],
      ),
    );
  }
}

/// Menunggu / Riwayat segmented control used by the approver view.
class MedicalClaimTabs extends StatelessWidget {
  const MedicalClaimTabs({
    required this.showHistory,
    required this.pendingCount,
    required this.onChanged,
    super.key,
  });

  final bool showHistory;
  final int pendingCount;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppPalette.field,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        children: [
          _tab(
            '${AppStrings.medicalClaimPendingTab} ($pendingCount)',
            selected: !showHistory,
            onTap: () => onChanged(false),
          ),
          _tab(
            AppStrings.medicalClaimHistoryTab,
            selected: showHistory,
            onTap: () => onChanged(true),
          ),
        ],
      ),
    );
  }

  Widget _tab(
    String label, {
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppPalette.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color: selected ? Colors.white : AppPalette.muted,
            ),
          ),
        ),
      ),
    );
  }
}

/// Status and month filters above the claim list.
class MedicalClaimFilterBar extends StatelessWidget {
  const MedicalClaimFilterBar({
    required this.status,
    required this.month,
    required this.onStatusChanged,
    required this.onMonthTap,
    super.key,
  });

  final MedicalClaimStatus? status;
  final DateTime month;
  final ValueChanged<MedicalClaimStatus?> onStatusChanged;
  final VoidCallback onMonthTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                AppStrings.medicalClaimStatusFilter,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: AppPalette.faint,
                ),
              ),
              const SizedBox(height: 7),
              _StatusField(status: status, onChanged: onStatusChanged),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: MonthYearField(
            label: AppStrings.medicalClaimMonthFilter,
            month: month,
            onTap: onMonthTap,
          ),
        ),
      ],
    );
  }
}

class _StatusField extends StatelessWidget {
  const _StatusField({required this.status, required this.onChanged});

  final MedicalClaimStatus? status;
  final ValueChanged<MedicalClaimStatus?> onChanged;

  @override
  Widget build(BuildContext context) {
    final selectedLabel = status?.label ?? AppStrings.medicalClaimStatusAll;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: () async {
          final selected = await showProfileOptions(
            context: context,
            title: AppStrings.medicalClaimStatusFilter,
            options: [
              AppStrings.medicalClaimStatusAll,
              for (final value in MedicalClaimStatus.values) value.label,
            ],
            selected: selectedLabel,
          );
          if (selected == null) return;
          if (selected == AppStrings.medicalClaimStatusAll) {
            onChanged(null);
            return;
          }
          for (final value in MedicalClaimStatus.values) {
            if (value.label == selected) {
              onChanged(value);
              return;
            }
          }
        },
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppPalette.fieldBorder),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  selectedLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppPalette.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: AppPalette.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One claim row, used by both the employee and approver lists.
class MedicalClaimCard extends StatelessWidget {
  const MedicalClaimCard({
    required this.claim,
    required this.onTap,
    this.showEmployee = false,
    super.key,
  });

  final MedicalClaim claim;
  final VoidCallback onTap;
  final bool showEmployee;

  @override
  Widget build(BuildContext context) {
    final subtitle = showEmployee
        ? '${claim.type.label} • ${claim.facility}'
        : claim.facility;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppPalette.cardBorder),
        boxShadow: AppPalette.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(15, 14, 15, 15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        claim.id,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          color: AppPalette.faint,
                        ),
                      ),
                    ),
                    MedicalClaimStatusPill(status: claim.status),
                  ],
                ),
                const SizedBox(height: 9),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        showEmployee ? claim.employeeName : claim.type.label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                          color: AppPalette.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 21,
                      color: AppPalette.faint,
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    height: 1.35,
                    color: AppPalette.muted,
                  ),
                ),
                if (showEmployee) ...[
                  const SizedBox(height: 2),
                  Text(
                    AppStrings.formatDate(claim.submittedAt),
                    style: const TextStyle(
                      fontSize: 11,
                      height: 1.35,
                      color: AppPalette.faint,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        AppStrings.medicalClaimNominalLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: AppPalette.muted,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      AppStrings.formatRupiah(claim.amount),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppPalette.ink,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Section heading used outside the white detail card.
class MedicalClaimSectionTitle extends StatelessWidget {
  const MedicalClaimSectionTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: AppPalette.ink,
      ),
    );
  }
}

/// Label/value row inside the claim detail card.
class MedicalClaimDetailRow extends StatelessWidget {
  const MedicalClaimDetailRow({
    required this.label,
    required this.value,
    super.key,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: AppPalette.muted,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                height: 1.4,
                color: AppPalette.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Supporting-document row with a download action.
class MedicalClaimAttachmentRow extends StatelessWidget {
  const MedicalClaimAttachmentRow({
    required this.name,
    required this.isPdf,
    required this.onDownload,
    super.key,
  });

  final String name;
  final bool isPdf;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: AppPalette.field,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: isPdf ? AppPalette.dangerSurface : AppPalette.infoSurface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isPdf ? Icons.picture_as_pdf_rounded : Icons.image_outlined,
              size: 20,
              color: isPdf ? AppPalette.danger : AppPalette.accent,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                height: 1.35,
                color: AppPalette.muted,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 34,
            height: 34,
            child: Material(
              color: AppPalette.infoSurface,
              shape: const CircleBorder(),
              child: InkWell(
                onTap: onDownload,
                customBorder: const CircleBorder(),
                child: const Center(
                  child: Icon(
                    Icons.download_rounded,
                    size: 18,
                    color: AppPalette.accent,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Three-step employee approval timeline.
class MedicalClaimTimeline extends StatelessWidget {
  const MedicalClaimTimeline({required this.steps, super.key});

  final List<MedicalClaimStep> steps;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var index = 0; index < steps.length; index++)
          _TimelineRow(step: steps[index], showLine: index < steps.length - 1),
      ],
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.step, required this.showLine});

  final MedicalClaimStep step;
  final bool showLine;

  @override
  Widget build(BuildContext context) {
    final (foreground, background, icon) = switch (step.state) {
      MedicalClaimStepState.done => (
        AppPalette.success,
        AppPalette.successSurface,
        Icons.check_rounded,
      ),
      MedicalClaimStepState.current => (
        AppPalette.priorityMedium,
        AppPalette.priorityMediumSurface,
        Icons.access_time_filled_rounded,
      ),
      MedicalClaimStepState.rejected => (
        AppPalette.danger,
        AppPalette.dangerSurface,
        Icons.close_rounded,
      ),
      MedicalClaimStepState.waiting => (
        AppPalette.priorityMedium,
        AppPalette.priorityMediumSurface,
        Icons.access_time_filled_rounded,
      ),
    };

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 20,
            child: Column(
              children: [
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: background,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 12, color: foreground),
                ),
                if (showLine)
                  Expanded(
                    child: Container(
                      width: 1,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: AppPalette.fieldBorder,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: showLine ? 18 : 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    step.title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppPalette.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    step.subtitle,
                    style: const TextStyle(
                      fontSize: 11.5,
                      height: 1.35,
                      color: AppPalette.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Empty state for a filter with no rows.
class MedicalClaimEmptyState extends StatelessWidget {
  const MedicalClaimEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 36),
      child: Column(
        children: [
          Icon(
            Icons.medical_information_outlined,
            size: 38,
            color: AppPalette.faint,
          ),
          SizedBox(height: 10),
          Text(
            AppStrings.medicalClaimEmpty,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppPalette.muted),
          ),
        ],
      ),
    );
  }
}

/// Decided-claim note card shown in the approver's read-only view.
class ClaimHrNoteSummary extends StatelessWidget {
  const ClaimHrNoteSummary({required this.note, super.key});

  final String note;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppPalette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            AppStrings.medicalClaimHrNoteLabel,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppPalette.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            note.trim().isEmpty ? '-' : note,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.45,
              color: AppPalette.muted,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom note field and the Tolak/Setujui actions shared by both local
/// claim modules.
class ClaimDecisionBar extends StatelessWidget {
  const ClaimDecisionBar({
    required this.controller,
    required this.noteMissing,
    required this.busy,
    required this.onChanged,
    required this.onApprove,
    required this.onReject,
    super.key,
  });

  final TextEditingController controller;
  final bool noteMissing;
  final bool busy;
  final VoidCallback onChanged;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppPalette.cardBorder)),
      ),
      padding: EdgeInsets.fromLTRB(16, 14, 16, bottomInset + 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            AppStrings.medicalClaimHrNoteLabel,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppPalette.muted,
            ),
          ),
          const SizedBox(height: 9),
          Container(
            constraints: const BoxConstraints(minHeight: 88),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(
                color: noteMissing ? AppPalette.danger : AppPalette.fieldBorder,
              ),
            ),
            child: TextField(
              controller: controller,
              minLines: 3,
              maxLines: 5,
              onChanged: (_) => onChanged(),
              style: const TextStyle(
                fontSize: 13.5,
                height: 1.45,
                color: AppPalette.ink,
              ),
              decoration: const InputDecoration(
                hintText: AppStrings.medicalClaimHrNoteHint,
                hintStyle: TextStyle(fontSize: 13.5, color: AppPalette.faint),
                isDense: true,
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            noteMissing
                ? AppStrings.medicalClaimHrNoteMissing
                : AppStrings.medicalClaimHrNoteHelper,
            style: TextStyle(
              fontSize: 10,
              fontWeight: noteMissing ? FontWeight.w600 : FontWeight.w400,
              color: noteMissing ? AppPalette.danger : AppPalette.faint,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: FilledButton(
                    onPressed: busy ? null : onReject,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppPalette.danger,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: const Color(0x99EF4444),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                    child: const Text(
                      AppStrings.medicalClaimReject,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: FilledButton(
                    onPressed: busy ? null : onApprove,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppPalette.accent,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: const Color(0x992F63FF),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                    child: const Text(
                      AppStrings.medicalClaimApprove,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
