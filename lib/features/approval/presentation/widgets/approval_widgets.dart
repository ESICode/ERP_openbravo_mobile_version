import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/approval_status_row.dart';
import '../../../leave/domain/entities/leave_request.dart';
import '../../../leave/presentation/widgets/leave_widgets.dart';
import '../../domain/entities/approval_history_entry.dart';

/// Tabs shared by the three approval queues.
enum ApprovalTab { pending, history }

/// Segmented control with the pending count on the first tab.
class ApprovalTabs extends StatelessWidget {
  const ApprovalTabs({
    required this.tab,
    required this.pendingCount,
    required this.onChanged,
    super.key,
  });

  final ApprovalTab tab;

  /// `null` while the queue is loading, so the count is not shown as zero.
  final int? pendingCount;
  final ValueChanged<ApprovalTab> onChanged;

  @override
  Widget build(BuildContext context) {
    final pendingLabel = pendingCount == null
        ? AppStrings.approvalsPendingTab
        : '${AppStrings.approvalsPendingTab} ($pendingCount)';

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: _TabButton(
              label: pendingLabel,
              selected: tab == ApprovalTab.pending,
              onTap: () => onChanged(ApprovalTab.pending),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _TabButton(
              label: AppStrings.approvalsHistoryTab,
              selected: tab == ApprovalTab.history,
              onTap: () => onChanged(ApprovalTab.history),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppPalette.accent : Colors.transparent,
      borderRadius: BorderRadius.circular(9),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 38,
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : AppPalette.muted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One pending document in an approval queue.
///
/// Mirrors [LeaveApprovalCard]: requester and status first, then the document
/// title, its duration line and the submission date.
class ApprovalQueueCard extends StatelessWidget {
  const ApprovalQueueCard({
    required this.requesterName,
    required this.subtitle,
    required this.detail,
    required this.submittedAt,
    required this.onTap,
    super.key,
  });

  final String requesterName;

  /// Document title shown under the requester, e.g. `Judul lembur`.
  final String subtitle;

  /// Duration line under the title.
  final String detail;

  final DateTime submittedAt;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
            padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              requesterName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppPalette.ink,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const LeaveStatusPill(status: LeaveStatus.pending),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          height: 1.3,
                          color: AppPalette.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        detail,
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.35,
                          color: AppPalette.muted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${AppStrings.approvalSubmittedPrefix}'
                        '${AppStrings.formatDate(submittedAt)}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppPalette.faint,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 22,
                  color: AppPalette.faint,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One pending manual-attendance row for the approver queue.
///
/// Shows only the clocks that exist: a clock-out-only request has no
/// "Jam masuk" row, and vice versa.
class AttendanceApprovalCard extends StatelessWidget {
  const AttendanceApprovalCard({
    required this.requesterName,
    required this.jamMasuk,
    required this.jamKeluar,
    required this.submittedAt,
    required this.onTap,
    super.key,
  });

  final String requesterName;
  final DateTime? jamMasuk;
  final DateTime? jamKeluar;
  final DateTime submittedAt;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        requesterName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppPalette.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const LeaveStatusPill(status: LeaveStatus.pending),
                  ],
                ),
                if (jamMasuk != null) ...[
                  const SizedBox(height: 8),
                  _AttendanceClockLine(
                    label: AppStrings.attendanceClockInLabel,
                    clock: jamMasuk!,
                  ),
                ],
                if (jamKeluar != null) ...[
                  const SizedBox(height: 6),
                  _AttendanceClockLine(
                    label: AppStrings.attendanceClockOutLabel,
                    clock: jamKeluar!,
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  '${AppStrings.approvalSubmittedPrefix}'
                  '${AppStrings.formatDate(submittedAt)}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppPalette.faint,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AttendanceClockLine extends StatelessWidget {
  const _AttendanceClockLine({required this.label, required this.clock});

  final String label;
  final DateTime clock;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 18,
          height: 18,
          decoration: const BoxDecoration(
            color: AppPalette.ink,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.arrow_downward_rounded,
            size: 12,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: AppPalette.muted,
          ),
        ),
        const SizedBox(width: 8),
        const Text(
          ':',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: AppPalette.muted,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          AppStrings.attendanceClockLabel(AppStrings.formatClock(clock)),
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            height: 1.2,
            color: AppPalette.ink,
          ),
        ),
      ],
    );
  }
}

/// Processed document row for the Riwayat tab.
///
/// Uses the same icon → approver → time row as the leave history, with an
/// optional document label on top so overtime and attendance entries are
/// distinguishable.
class ApprovalHistoryCard extends StatelessWidget {
  const ApprovalHistoryCard({
    required this.entry,
    this.documentLabel,
    this.selfName,
    this.onTap,
    super.key,
  });

  final ApprovalHistoryEntry entry;
  final String? documentLabel;

  /// Used when the backend stored a custom note without the
  /// `Disetujui oleh <nama>` prefix.
  final String? selfName;

  final VoidCallback? onTap;

  bool get _hasParsedName =>
      entry.approverName.trim().isNotEmpty &&
      entry.approverName != AppStrings.leaveApproverFallback;

  @override
  Widget build(BuildContext context) {
    final approverName = _hasParsedName
        ? entry.approverName
        : (selfName?.trim().isNotEmpty == true
              ? selfName!.trim()
              : entry.approverName);

    final content = Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (documentLabel != null) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    documentLabel!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppPalette.ink,
                    ),
                  ),
                ),
                if (onTap != null)
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: AppPalette.faint,
                  ),
              ],
            ),
            const SizedBox(height: 6),
          ],
          ApprovalStatusRow(
            icon: entry.status.icon,
            statusLabel: entry.status.approvalLabel,
            statusColor: entry.status.approvalColor,
            statusBackground: entry.status.approvalSurface,
            decidedAt: entry.decidedAt,
            approverName: approverName,
            note: entry.note,
          ),
        ],
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppPalette.cardBorder),
        boxShadow: AppPalette.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? content
          : Material(
              color: Colors.transparent,
              child: InkWell(onTap: onTap, child: content),
            ),
    );
  }
}

/// Decision note field shown above the Setujui / Tolak bar.
class ApprovalNoteField extends StatelessWidget {
  const ApprovalNoteField({
    required this.controller,
    required this.focusNode,
    required this.label,
    required this.missing,
    required this.onChanged,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String label;
  final bool missing;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppPalette.ink,
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: controller,
          focusNode: focusNode,
          maxLines: 4,
          minLines: 4,
          onChanged: (_) => onChanged(),
          textAlignVertical: TextAlignVertical.top,
          style: const TextStyle(fontSize: 13, color: AppPalette.ink),
          decoration: InputDecoration(
            hintText: AppStrings.approvalNoteHint,
            hintStyle: const TextStyle(fontSize: 13, color: AppPalette.faint),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: missing ? AppPalette.danger : AppPalette.cardBorder,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: missing ? AppPalette.danger : AppPalette.accent,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          AppStrings.approvalNoteRequired,
          style: TextStyle(
            fontSize: 11,
            fontWeight: missing ? FontWeight.w600 : FontWeight.w400,
            color: AppPalette.danger,
          ),
        ),
      ],
    );
  }
}

/// Bottom Setujui / Tolak bar.
class ApprovalDecisionBar extends StatelessWidget {
  const ApprovalDecisionBar({
    required this.busy,
    required this.onApprove,
    required this.onReject,
    super.key,
  });

  final bool busy;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: const BoxDecoration(color: Colors.white),
        child: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 52,
                child: FilledButton(
                  onPressed: busy ? null : onReject,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppPalette.danger,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: AppPalette.danger.withAlpha(120),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: const Text(AppStrings.approvalReject),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 52,
                child: FilledButton(
                  onPressed: busy ? null : onApprove,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppPalette.accent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: busy
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(AppStrings.approvalApprove),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ApprovalLoading extends StatelessWidget {
  const ApprovalLoading({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 36),
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class ApprovalEmpty extends StatelessWidget {
  const ApprovalEmpty(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Center(
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 13, color: AppPalette.muted),
        ),
      ),
    );
  }
}

class ApprovalError extends StatelessWidget {
  const ApprovalError({
    required this.message,
    required this.onRetry,
    super.key,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 42,
            color: AppPalette.faint,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppPalette.muted),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: onRetry,
            child: const Text(AppStrings.tryAgain),
          ),
        ],
      ),
    );
  }
}
