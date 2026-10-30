import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../core/l10n/app_strings.dart';
import '../state/auth_controller.dart';
import '../state/password_reset_controller.dart';
import '../widgets/logout_action.dart';

/// The signed-in account, with a shortcut to the local password-reset flow.
///
/// Everything here comes from the session that login already produced (and
/// keeps up to date on resume), so opening the page costs no request. The
/// pull-to-refresh gesture re-runs `revalidate()` for the case where the user
/// was renamed or the session was revoked elsewhere.
class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(currentSessionProvider);
    final theme = Theme.of(context);

    // The router redirects to login as soon as the session disappears; this is
    // only the one frame in between.
    if (session == null) {
      return const Scaffold(body: SizedBox.expand());
    }

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.myProfile)),
      body: RefreshIndicator(
        onRefresh: () => ref.read(authControllerProvider.notifier).revalidate(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
          children: [
            Center(
              child: CircleAvatar(
                radius: 44,
                backgroundColor: theme.colorScheme.primaryContainer,
                foregroundColor: theme.colorScheme.onPrimaryContainer,
                child: Text(
                  session.initials,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              session.displayName,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              AppStrings.signedInAs(session.username),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  _InfoTile(
                    icon: Icons.badge_outlined,
                    label: AppStrings.displayName,
                    value: session.displayName,
                  ),
                  const Divider(height: 1),
                  _InfoTile(
                    icon: Icons.alternate_email,
                    label: AppStrings.username,
                    value: session.username,
                  ),
                  const Divider(height: 1),
                  _InfoTile(
                    icon: Icons.apartment_outlined,
                    label: AppStrings.organization,
                    value: session.organization ?? '—',
                  ),
                  const Divider(height: 1),
                  _InfoTile(
                    icon: Icons.fingerprint,
                    label: AppStrings.userId,
                    value: session.userId,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text(
                AppStrings.security,
                style: theme.textTheme.labelSmall?.copyWith(
                  letterSpacing: 1.1,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Card(
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                leading: const Icon(Icons.lock_reset),
                title: const Text(AppStrings.resetPassword),
                subtitle: const Text(AppStrings.resetPasswordSubtitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  ref.read(passwordResetControllerProvider.notifier).reset();
                  context.push(
                    Routes.forgotPassword,
                    extra: PasswordResetRequest(
                      origin: PasswordResetOrigin.profile,
                      identifier: session.username,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
            const LogoutButton(),
          ],
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      leading: Icon(icon, size: 22),
      title: Text(
        label,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      subtitle: Text(value, style: theme.textTheme.bodyLarge),
    );
  }
}
