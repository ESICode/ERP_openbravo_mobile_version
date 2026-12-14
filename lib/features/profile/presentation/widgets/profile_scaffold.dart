import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/widgets/app_page_header.dart';
import 'profile_bottom_bar.dart';

/// Shared page frame for the profile detail screens.
///
/// Keeps the blue header, light status-bar icons and the profile bottom bar in
/// one place so the profile screens stay visually identical.
class ProfileScaffold extends StatelessWidget {
  const ProfileScaffold({
    required this.title,
    required this.subtitle,
    required this.body,
    super.key,
  });

  final String title;
  final String subtitle;

  /// Usually a [ListView] so the form scrolls above the keyboard.
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;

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
        body: Column(
          children: [
            AppPageHeader(
              title: title,
              subtitle: subtitle,
              topInset: topInset,
              onBack: () => _back(context),
            ),
            Expanded(child: body),
          ],
        ),
        bottomNavigationBar: const ProfileBottomBar(),
      ),
    );
  }

  static void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.profile);
    }
  }
}
