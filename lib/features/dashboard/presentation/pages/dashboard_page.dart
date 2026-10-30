import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/confirm_exit.dart';
import '../../../auth/presentation/state/auth_controller.dart';
import '../../../auth/presentation/widgets/account_menu_button.dart';
import '../../../auth/presentation/widgets/logout_action.dart';
import '../../../notifications/presentation/widgets/notification_bell.dart';
import '../data/dashboard_fixtures.dart';
import '../widgets/dashboard_cards.dart';

/// Signed-in landing page.
///
/// The data is intentionally local for now: the app does not have attendance,
/// leave or announcement endpoints. Only the user's name and today's date are
/// real; everything else comes from [DashboardFixtures].
class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(currentSessionProvider);

    // The router redirects to login as soon as the session disappears; this is
    // only the one frame in between.
    if (session == null) {
      return const Scaffold(body: SizedBox.expand());
    }

    final displayName = session.displayName.trim().isEmpty
        ? session.username
        : session.displayName;
    final date = AppStrings.formatDate(DateTime.now());

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        unawaited(_handleBack(context));
      },
      child: Scaffold(
        drawer: const _DashboardDrawer(),
        appBar: AppBar(
          leading: Builder(
            builder: (context) => IconButton(
              tooltip: AppStrings.menu,
              icon: const Icon(Icons.menu),
              onPressed: () => Scaffold.of(context).openDrawer(),
            ),
          ),
          actions: [const NotificationBell(), const AccountMenuButton()],
        ),
        body: RefreshIndicator(
          onRefresh: () =>
              ref.read(authControllerProvider.notifier).revalidate(),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              DashboardWelcomeBanner(
                displayName: displayName,
                date: date,
                onClockTap: () =>
                    _showMessage(context, AppStrings.featureComingSoon),
              ),
              const SizedBox(height: 20),
              const DashboardStatsGrid(stats: DashboardFixtures.stats),
              const SizedBox(height: 24),
              DashboardQuickActions(
                items: DashboardFixtures.actions,
                onTap: (action) => _handleAction(context, action),
              ),
              const SizedBox(height: 24),
              DashboardSectionHeader(
                title: AppStrings.announcements,
                onSeeAll: () =>
                    _showMessage(context, AppStrings.featureComingSoon),
              ),
              DashboardAnnouncementCard(
                announcement: DashboardFixtures.announcement,
                date: date,
              ),
              const SizedBox(height: 24),
              DashboardSectionHeader(
                title: AppStrings.recentActivity,
                onSeeAll: () =>
                    _showMessage(context, AppStrings.featureComingSoon),
              ),
              const DashboardActivityCard(activity: DashboardFixtures.activity),
            ],
          ),
        ),
      ),
    );
  }

  /// This is the app's root page, so back asks before closing.
  static Future<void> _handleBack(BuildContext context) async {
    if (await confirmExit(context)) {
      await SystemNavigator.pop();
    }
  }

  static void _handleAction(BuildContext context, DashboardAction action) {
    if (action == DashboardAction.profile) {
      context.push(Routes.profile);
      return;
    }
    _showMessage(context, AppStrings.featureComingSoon);
  }

  static void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _DashboardDrawer extends ConsumerWidget {
  const _DashboardDrawer();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final session = ref.watch(currentSessionProvider);

    if (session == null) {
      return const Drawer(child: SizedBox.shrink());
    }

    final displayName = session.displayName.trim().isEmpty
        ? session.username
        : session.displayName;

    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: colors.primaryContainer,
                    foregroundColor: colors.onPrimaryContainer,
                    child: Text(
                      session.initials,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '@${session.username}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text(AppStrings.myProfile),
              onTap: () => _go(context, Routes.profile),
            ),
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: const Text(AppStrings.settings),
              onTap: () => _go(context, Routes.settings),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text(AppStrings.signOut),
              onTap: () => confirmAndLogout(context, ref),
            ),
          ],
        ),
      ),
    );
  }

  /// Closes the drawer first, then pushes the destination using the router
  /// captured before the drawer context goes away.
  void _go(BuildContext context, String location) {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.push(location);
  }
}
