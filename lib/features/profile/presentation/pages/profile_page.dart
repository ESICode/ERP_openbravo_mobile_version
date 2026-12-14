import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../../auth/presentation/state/auth_controller.dart';
import '../../../auth/presentation/widgets/logout_action.dart';
import '../../../notifications/presentation/widgets/notification_sheet.dart';
import '../../profile_providers.dart';
import '../state/profile_controller.dart';
import '../utils/name_initials.dart';
import '../widgets/profile_bottom_bar.dart';
import '../widgets/profile_identity_card.dart';
import '../widgets/profile_menu_card.dart';

/// Main Profil saya page.
///
/// Identity comes from the signed-in [AuthSession]. Rows open a profile detail
/// page, an existing flow (notifications, sign-out), or a placeholder until the
/// matching ERP endpoint exists.
class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(currentSessionProvider);

    // The router redirects to login when the session disappears; this covers
    // the single frame in between.
    if (session == null) {
      return const Scaffold(body: SizedBox.expand());
    }

    final topInset = MediaQuery.paddingOf(context).top;
    // Starts `GET /api/profile/me` as soon as the user opens Profil saya. The
    // controller is hydrated when it finishes, so the identity card and the
    // form pages below use the server values.
    ref.watch(profileLoadProvider);
    // Identity comes from the same sources as the forms: `Nama lengkap` on
    // Informasi pribadi and the employee number on Data kepegawaian.
    final name = ref.watch(profileFullNameProvider);
    final employeeId = ref.watch(profileEmployeeIdProvider);
    final position = ref.watch(profilePositionProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppPalette.page,
        body: Stack(
          children: [
            RefreshIndicator(
              onRefresh: () => _refresh(ref, context),
              color: AppPalette.accent,
              backgroundColor: Colors.white,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                children: [
                  Stack(
                    children: [
                      AppPageHeader(
                        title: AppStrings.profileTitle,
                        subtitle: AppStrings.profileSubtitle,
                        topInset: topInset,
                        showBack: false,
                        titleSize: 24,
                        roundedBottom: true,
                        height: topInset + 112,
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(16, topInset + 82, 16, 28),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ProfileIdentityCard(
                              initial: nameInitial(name),
                              displayName: name,
                              employeeId: employeeId,
                              position: position,
                              onEdit: () => _comingSoon(context),
                            ),
                            const ProfileSectionLabel(
                              label: AppStrings.myAccountSection,
                            ),
                            ProfileMenuCard(
                              rows: [
                                ProfileMenuRow(
                                  icon: Icons.person_outline_rounded,
                                  title: AppStrings.personalInfo,
                                  subtitle: AppStrings.personalInfoSubtitle,
                                  onTap: () => context.go(Routes.personalInfo),
                                ),
                                ProfileMenuRow(
                                  icon: Icons.work_outline_rounded,
                                  title: AppStrings.employmentData,
                                  subtitle: AppStrings.employmentDataSubtitle,
                                  onTap: () => context.go(Routes.employment),
                                ),
                                ProfileMenuRow(
                                  icon: Icons.account_balance_outlined,
                                  title: AppStrings.bankAccount,
                                  subtitle: AppStrings.bankAccountSubtitle,
                                  onTap: () => context.go(Routes.bankAccount),
                                ),
                              ],
                            ),
                            const ProfileSectionLabel(
                              label: AppStrings.settingsSection,
                            ),
                            ProfileMenuCard(
                              rows: [
                                ProfileMenuRow(
                                  icon: Icons.lock_outline_rounded,
                                  title: AppStrings.accountSecurity,
                                  subtitle: AppStrings.accountSecuritySubtitle,
                                  onTap: () => _comingSoon(context),
                                ),
                                ProfileMenuRow(
                                  icon: Icons.notifications_none_rounded,
                                  title: AppStrings.notifications,
                                  subtitle:
                                      AppStrings.notificationSettingsSubtitle,
                                  onTap: () =>
                                      showNotificationSheet(context, ref),
                                ),
                              ],
                            ),
                            const ProfileSectionLabel(
                              label: AppStrings.helpInfoSection,
                            ),
                            ProfileMenuCard(
                              rows: [
                                ProfileMenuRow(
                                  icon: Icons.help_outline_rounded,
                                  title: AppStrings.helpCenter,
                                  subtitle: AppStrings.helpCenterSubtitle,
                                  onTap: () => _comingSoon(context),
                                ),
                                ProfileMenuRow(
                                  icon: Icons.info_outline_rounded,
                                  title: AppStrings.aboutApp,
                                  subtitle: AppStrings.aboutAppSubtitle,
                                  onTap: () => _showAbout(context),
                                ),
                              ],
                            ),
                            const SizedBox(height: 22),
                            _SignOutButton(
                              onPressed: () => confirmAndLogout(context, ref),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Keeps the status bar blue while the page scrolls underneath.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: topInset,
              child: const IgnorePointer(
                child: ColoredBox(color: AppPalette.headerTop),
              ),
            ),
          ],
        ),
        bottomNavigationBar: const ProfileBottomBar(isMainProfile: true),
      ),
    );
  }

  /// Revalidates the session and reloads the employee profile.
  ///
  /// A failed profile refresh keeps the values already on screen and shows the
  /// middleware message, matching the other API-backed screens.
  Future<void> _refresh(WidgetRef ref, BuildContext context) async {
    await ref.read(authControllerProvider.notifier).revalidate();
    try {
      ref.invalidate(profileLoadProvider);
      await ref.read(profileLoadProvider.future);
    } on Failure catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  static void _showAbout(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: AppStrings.appTitle,
      applicationVersion: AppStrings.appVersion,
      applicationIcon: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Image.asset(
          'assets/branding/esi_erp_logo.png',
          width: 52,
          height: 52,
          fit: BoxFit.contain,
        ),
      ),
      children: const [Text(AppStrings.aboutAppDescription)],
    );
  }

  static void _comingSoon(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text(AppStrings.featureComingSoon)),
      );
  }
}

/// Soft red sign-out action at the bottom of the page.
class _SignOutButton extends StatelessWidget {
  const _SignOutButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: Material(
        color: AppPalette.dangerSurface,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.logout_rounded, size: 18, color: AppPalette.danger),
              SizedBox(width: 8),
              Text(
                AppStrings.signOutAccount,
                style: TextStyle(
                  color: AppPalette.danger,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
