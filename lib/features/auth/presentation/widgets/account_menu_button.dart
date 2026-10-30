import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../core/l10n/app_strings.dart';
import '../state/auth_controller.dart';
import 'logout_action.dart';

enum _AccountAction { profile, settings, signOut }

/// Avatar in the top-right corner that opens the account menu.
///
/// Used by the dashboard shell; the menu holds the account destinations and
/// sign-out.
class AccountMenuButton extends ConsumerWidget {
  const AccountMenuButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(currentSessionProvider);
    final colors = Theme.of(context).colorScheme;

    return PopupMenuButton<_AccountAction>(
      tooltip: AppStrings.account,
      position: PopupMenuPosition.under,
      offset: const Offset(0, 6),
      // No fade or scale: the menu is either there or it is not.
      popUpAnimationStyle: AnimationStyle.noAnimation,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      onSelected: (action) => _handle(context, ref, action),
      itemBuilder: (context) => const [
        PopupMenuItem(
          value: _AccountAction.profile,
          child: _MenuRow(
            icon: Icons.person_outline,
            label: AppStrings.myProfile,
          ),
        ),
        PopupMenuItem(
          value: _AccountAction.settings,
          child: _MenuRow(
            icon: Icons.settings_outlined,
            label: AppStrings.settings,
          ),
        ),
        PopupMenuDivider(),
        PopupMenuItem(
          value: _AccountAction.signOut,
          child: _MenuRow(icon: Icons.logout, label: AppStrings.signOut),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: CircleAvatar(
          radius: 16,
          backgroundColor: colors.primaryContainer,
          foregroundColor: colors.onPrimaryContainer,
          child: Text(
            session?.initials ?? '?',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }

  Future<void> _handle(
    BuildContext context,
    WidgetRef ref,
    _AccountAction action,
  ) async {
    switch (action) {
      case _AccountAction.profile:
        await context.push(Routes.profile);
      case _AccountAction.settings:
        await context.push(Routes.settings);
      case _AccountAction.signOut:
        await confirmAndLogout(context, ref);
    }
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [Icon(icon, size: 20), const SizedBox(width: 12), Text(label)],
    );
  }
}
