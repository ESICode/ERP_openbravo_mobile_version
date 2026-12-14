import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../state/profile_controller.dart';
import '../widgets/profile_data_gate.dart';
import '../widgets/profile_form_card.dart';
import '../widgets/profile_info_panel.dart';
import '../widgets/profile_scaffold.dart';

/// Read-only employment details managed by HRD.
///
/// The page waits for `GET /api/profile/me`; ID Karyawan, Jabatan, Departemen,
/// Status kepegawaian, Tanggal bergabung and Atasan langsung come from it.
/// Lokasi kerja is not in the response and stays blank.
class EmploymentDataPage extends ConsumerWidget {
  const EmploymentDataPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ProfileScaffold(
      title: AppStrings.employmentData,
      subtitle: AppStrings.employmentDataPageSubtitle,
      body: ProfileDataGate(builder: (_) => const _EmploymentDataForm()),
    );
  }
}

class _EmploymentDataForm extends ConsumerWidget {
  const _EmploymentDataForm();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final employment = ref.watch(profileControllerProvider).employment;
    final employeeId = ref.watch(profileEmployeeIdProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 28),
      children: [
        ProfileFormCard(
          fields: [
            ProfileReadOnlyField(
              label: AppStrings.employeeIdLabel,
              value: employeeId,
              muted: true,
            ),
            ProfileReadOnlyField(
              label: AppStrings.employeePositionLabel,
              value: employment.position,
              muted: true,
            ),
            ProfileReadOnlyField(
              label: AppStrings.employeeDepartmentLabel,
              value: employment.department,
              muted: true,
            ),
            ProfileReadOnlyField(
              label: AppStrings.workLocationLabel,
              value: employment.workLocation,
              muted: true,
            ),
            ProfileReadOnlyField(
              label: AppStrings.employmentStatusLabel,
              value: employment.employmentStatus,
              muted: true,
            ),
            ProfileReadOnlyField(
              label: AppStrings.joinDateLabel,
              value: employment.joinDate == null
                  ? ''
                  : AppStrings.formatDate(employment.joinDate!),
              muted: true,
            ),
            ProfileReadOnlyField(
              label: AppStrings.supervisorLabel,
              value: employment.supervisor,
              muted: true,
            ),
          ],
        ),
        const SizedBox(height: 18),
        const ProfileInfoPanel(
          title: AppStrings.employmentHrdTitle,
          body: AppStrings.employmentHrdBody,
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 52,
          child: OutlinedButton(
            onPressed: () => _contactHrd(context),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppPalette.accent,
              backgroundColor: Colors.white,
              side: const BorderSide(color: AppPalette.fieldBorder),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              textStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: const Text(AppStrings.contactHrd),
          ),
        ),
      ],
    );
  }

  static void _contactHrd(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text(AppStrings.contactHrdComingSoon)),
      );
  }
}
