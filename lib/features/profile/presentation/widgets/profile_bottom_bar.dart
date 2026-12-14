import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_bottom_bar.dart';

/// Bottom bar used by every profile screen, with Profil selected.
///
/// The dashboard keeps its own callbacks; here Beranda returns to the
/// dashboard and Profil returns to the main profile page.
class ProfileBottomBar extends StatelessWidget {
  const ProfileBottomBar({this.isMainProfile = false, super.key});

  /// On the root profile page tapping Profil is a no-op.
  final bool isMainProfile;

  @override
  Widget build(BuildContext context) {
    return AppBottomBar(
      selected: AppTab.profile,
      onHome: () => context.go(Routes.dashboard),
      onApplications: () => _comingSoon(context),
      onScan: () => _comingSoon(context),
      onActivity: () => _comingSoon(context),
      onProfile: () {
        if (isMainProfile) return;
        context.go(Routes.profile);
      },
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
