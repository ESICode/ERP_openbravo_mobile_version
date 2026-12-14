import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../core/l10n/app_strings.dart';
import '../widgets/profile_menu_card.dart';
import '../widgets/profile_scaffold.dart';

/// Hub for the three personal-data forms.
class PersonalInfoPage extends StatelessWidget {
  const PersonalInfoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ProfileScaffold(
      title: AppStrings.personalInfo,
      subtitle: AppStrings.personalInfoSubtitle,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 24),
        children: [
          ProfileMenuCard(
            rows: [
              ProfileMenuRow(
                icon: Icons.person_outline_rounded,
                title: AppStrings.personalData,
                subtitle: AppStrings.personalDataSubtitle,
                onTap: () => context.go(Routes.personalData),
              ),
              ProfileMenuRow(
                icon: Icons.account_balance_wallet_outlined,
                title: AppStrings.contactAddress,
                subtitle: AppStrings.contactAddressSubtitle,
                onTap: () => context.go(Routes.contactAddress),
              ),
              ProfileMenuRow(
                icon: Icons.account_balance_outlined,
                title: AppStrings.emergencyContact,
                subtitle: AppStrings.emergencyContactSubtitle,
                onTap: () => context.go(Routes.emergencyContact),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
