import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../../profile/presentation/widgets/profile_menu_card.dart';

/// Hub with the approval queues (cuti, lembur, absen, medical claim,
/// reimbursement).
///
/// It follows the **Informasi Pribadi** layout (blue header plus one grouped
/// menu card) without the Profil bottom bar, because this page belongs to the
/// dashboard flow.
class ApprovalHubPage extends StatelessWidget {
  const ApprovalHubPage({super.key});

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
              title: AppStrings.approvalHubTitle,
              subtitle: AppStrings.approvalHubSubtitle,
              topInset: topInset,
              titleSize: 22,
              subtitleIndent: false,
              onBack: () => _back(context),
            ),
            Expanded(
              child: SafeArea(
                top: false,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 22, 16, 24),
                  children: [
                    ProfileMenuCard(
                      rows: [
                        ProfileMenuRow(
                          icon: Icons.event_available_outlined,
                          title: AppStrings.approvalLeaveMenu,
                          subtitle: AppStrings.approvalLeaveMenuSubtitle,
                          onTap: () => context.push(Routes.approvalLeave),
                        ),
                        ProfileMenuRow(
                          icon: Icons.schedule_rounded,
                          title: AppStrings.approvalOvertimeMenu,
                          subtitle: AppStrings.approvalOvertimeMenuSubtitle,
                          onTap: () => context.push(Routes.approvalOvertime),
                        ),
                        ProfileMenuRow(
                          icon: Icons.fingerprint_rounded,
                          title: AppStrings.approvalAttendanceMenu,
                          subtitle: AppStrings.approvalAttendanceMenuSubtitle,
                          onTap: () => context.push(Routes.approvalAttendance),
                        ),
                        ProfileMenuRow(
                          icon: Icons.medical_services_rounded,
                          title: AppStrings.approvalMedicalClaimMenu,
                          subtitle: AppStrings.approvalMedicalClaimMenuSubtitle,
                          onTap: () =>
                              context.push(Routes.approvalMedicalClaim),
                        ),
                        ProfileMenuRow(
                          icon: Icons.request_quote_rounded,
                          title: AppStrings.approvalReimbursementMenu,
                          subtitle:
                              AppStrings.approvalReimbursementMenuSubtitle,
                          onTap: () =>
                              context.push(Routes.approvalReimbursement),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.dashboard);
    }
  }
}
