import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../medical_claim/presentation/widgets/medical_claim_widgets.dart';
import '../../domain/entities/reimbursement_claim.dart';

/// One reimbursement row, used by the employee and approver lists.
class ReimbursementClaimCard extends StatelessWidget {
  const ReimbursementClaimCard({
    required this.claim,
    required this.onTap,
    this.showEmployee = false,
    super.key,
  });

  final ReimbursementClaim claim;
  final VoidCallback onTap;
  final bool showEmployee;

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
                        showEmployee ? claim.employeeName : claim.title,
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
                if (showEmployee) ...[
                  const SizedBox(height: 4),
                  Text(
                    claim.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      height: 1.35,
                      color: AppPalette.muted,
                    ),
                  ),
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

/// Empty state for a reimbursement filter with no rows.
class ReimbursementEmptyState extends StatelessWidget {
  const ReimbursementEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 36),
      child: Column(
        children: [
          Icon(Icons.request_quote_outlined, size: 38, color: AppPalette.faint),
          SizedBox(height: 10),
          Text(
            AppStrings.reimbursementEmpty,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppPalette.muted),
          ),
        ],
      ),
    );
  }
}
