import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../domain/entities/leave_request.dart';
import '../../domain/entities/pending_leave_approval.dart';
import 'leave_widgets.dart';

/// One document waiting for the signed-in approver.
///
/// Matches the **Pengajuan tim** card: requester and status first, then the
/// leave type, the date range and finally the submission date.
class LeaveApprovalCard extends StatelessWidget {
  const LeaveApprovalCard({
    required this.approval,
    required this.onTap,
    super.key,
  });

  final PendingLeaveApproval approval;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final leaveType = approval.displayTitle.isEmpty
        ? AppStrings.leaveFallbackTitle
        : approval.displayTitle;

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
                              approval.requesterName,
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
                        leaveType,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppPalette.muted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${AppStrings.formatDateRange(approval.startDate, approval.endDate)}'
                        ' • ${AppStrings.leaveDayCount(approval.totalDays)}',
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.35,
                          color: AppPalette.muted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${AppStrings.leaveSubmittedPrefix}'
                        '${AppStrings.formatDate(approval.submittedAt)}',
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
