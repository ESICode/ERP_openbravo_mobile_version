import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';

/// Asks before leaving the app from a root screen.
///
/// Shared by the signed-in dashboard and the login screen so the wording and
/// the action order are identical everywhere.
Future<bool> confirmExit(BuildContext context) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text(AppStrings.exitTitle),
      content: const Text(AppStrings.exitMessage),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text(AppStrings.stay),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text(AppStrings.exit),
        ),
      ],
    ),
  );
  return result ?? false;
}
