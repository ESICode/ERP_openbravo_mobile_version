import 'package:flutter/material.dart';

import '../../app/theme/app_palette.dart';
import '../l10n/app_strings.dart';

/// Asks before an approver commits a Setujui / Tolak decision.
///
/// Returns `true` only when the approver confirms; dismissing the dialog or
/// choosing Batal returns `false`.
Future<bool> confirmApprovalDecision(
  BuildContext context, {
  required bool approve,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(
        approve
            ? AppStrings.approvalApproveConfirmTitle
            : AppStrings.approvalRejectConfirmTitle,
      ),
      content: Text(
        approve
            ? AppStrings.approvalApproveConfirmBody
            : AppStrings.approvalRejectConfirmBody,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text(AppStrings.approvalCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: approve ? AppPalette.accent : AppPalette.danger,
            foregroundColor: Colors.white,
          ),
          child: Text(
            approve
                ? AppStrings.approvalApproveConfirmAction
                : AppStrings.approvalRejectConfirmAction,
          ),
        ),
      ],
    ),
  );
  return result ?? false;
}
