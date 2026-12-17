import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../notifications/presentation/state/notifications_controller.dart';
import '../state/auth_controller.dart';

/// Shared confirmation flow for the account menu and the profile page, so there
/// is exactly one place that signs a user out.
Future<void> confirmAndLogout(BuildContext context, WidgetRef ref) async {
  final result = await showDialog<({bool confirmed, bool deleteLocalData})>(
    context: context,
    builder: (_) => const _SignOutDialog(),
  );

  if (result != null && result.confirmed) {
    await ref
        .read(authControllerProvider.notifier)
        .logout(deleteLocalData: result.deleteLocalData);
    ref.read(notificationsControllerProvider.notifier).clear();
  }
}

class _SignOutDialog extends StatefulWidget {
  const _SignOutDialog();

  @override
  State<_SignOutDialog> createState() => _SignOutDialogState();
}

class _SignOutDialogState extends State<_SignOutDialog> {
  bool _deleteLocalData = false;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(AppStrings.signOutTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(AppStrings.signOutMessage),
          const SizedBox(height: 8),
          CheckboxListTile(
            value: _deleteLocalData,
            onChanged: (value) =>
                setState(() => _deleteLocalData = value ?? false),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text(AppStrings.signOutDeleteLocalData),
            subtitle: const Text(AppStrings.signOutDeleteLocalDataHint),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () =>
              Navigator.of(context)
                  .pop((confirmed: false, deleteLocalData: _deleteLocalData)),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.of(context)
                  .pop((confirmed: true, deleteLocalData: _deleteLocalData)),
          child: const Text(AppStrings.signOut),
        ),
      ],
    );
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
