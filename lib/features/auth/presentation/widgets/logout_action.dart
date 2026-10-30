import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../notifications/presentation/state/notifications_controller.dart';
import '../state/auth_controller.dart';

/// Shared confirmation flow for the account menu and the profile page, so there
/// is exactly one place that signs a user out.
Future<void> confirmAndLogout(BuildContext context, WidgetRef ref) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text(AppStrings.signOutTitle),
      content: const Text(AppStrings.signOutMessage),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text(AppStrings.signOut),
        ),
      ],
    ),
  );

  if (confirmed ?? false) {
    await ref.read(authControllerProvider.notifier).logout();
    ref.read(notificationsControllerProvider.notifier).clear();
  }
}

/// Full-width sign-out button for the profile page.
class LogoutButton extends ConsumerWidget {
  const LogoutButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppButton(
      label: AppStrings.signOut,
      icon: Icons.logout,
      onPressed: () => confirmAndLogout(context, ref),
    );
  }
}
