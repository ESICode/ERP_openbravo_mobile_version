import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../../profile/presentation/state/profile_controller.dart';
import '../../../profile/presentation/widgets/profile_form_card.dart';
import '../../domain/entities/medical_claim.dart';
import '../../medical_claim_providers.dart';
import '../widgets/medical_claim_form_fields.dart';

/// Local medical-claim form.
///
/// Nothing is uploaded: the picked attachment name is stored with the local
/// claim so the summary/detail screens can show the complete flow.
class MedicalClaimCreatePage extends ConsumerStatefulWidget {
  const MedicalClaimCreatePage({super.key});

  @override
  ConsumerState<MedicalClaimCreatePage> createState() =>
      _MedicalClaimCreatePageState();
}

class _MedicalClaimCreatePageState
    extends ConsumerState<MedicalClaimCreatePage> {
  static const int _maxAttachmentBytes = 5 * 1024 * 1024;

  MedicalClaimType _type = MedicalClaimType.outpatient;
  final _facility = TextEditingController();
  final _amount = TextEditingController();
  final _description = TextEditingController();

  MedicalClaimAttachment? _attachment;
  Set<String> _errors = {};
  bool _pickingAttachment = false;
  bool _submitting = false;

  @override
  void dispose() {
    _facility.dispose();
    _amount.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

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
              title: AppStrings.medicalClaimCreateTitle,
              subtitle: AppStrings.medicalClaimCreateSubtitle,
              topInset: topInset,
              subtitleIndent: false,
              onBack: () => _back(context),
            ),
            Expanded(
              child: SafeArea(
                top: false,
                bottom: false,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
                  children: [
                    const Text(
                      AppStrings.medicalClaimFormTitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppPalette.ink,
                      ),
                    ),
                    const SizedBox(height: 26),
                    MedicalClaimSelectField(
                      label: AppStrings.medicalClaimTypeLabel,
                      value: _type.label,
                      onTap: _pickType,
                    ),
                    const SizedBox(height: 20),
                    MedicalClaimTextField(
                      label: AppStrings.medicalClaimFacilityLabel,
                      controller: _facility,
                      hint: AppStrings.medicalClaimFacilityHint,
                      hasError: _errors.contains('facility'),
                      onChanged: (_) => _clear('facility'),
                    ),
                    const SizedBox(height: 20),
                    MedicalClaimTextField(
                      label: AppStrings.medicalClaimAmountLabel,
                      controller: _amount,
                      hint: AppStrings.medicalClaimAmountHint,
                      keyboardType: TextInputType.number,
                      prefixText: 'Rp.',
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        MedicalClaimAmountFormatter(),
                      ],
                      hasError: _errors.contains('amount'),
                      onChanged: (_) => _clear('amount'),
                    ),
                    const SizedBox(height: 20),
                    MedicalClaimTextField(
                      label: AppStrings.medicalClaimDescriptionLabel,
                      controller: _description,
                      hint: AppStrings.medicalClaimDescriptionHint,
                      maxLines: 4,
                      hasError: _errors.contains('description'),
                      onChanged: (_) => _clear('description'),
                    ),
                    const SizedBox(height: 20),
                    const MedicalClaimFormLabel(
                      label: AppStrings.medicalClaimAttachmentLabel,
                      suffix: AppStrings.medicalClaimAttachmentOptional,
                    ),
                    const SizedBox(height: 9),
                    MedicalClaimAttachmentField(
                      attachment: _attachment,
                      onPick: _pickingAttachment ? () {} : _pickAttachment,
                      onRemove: () => setState(() => _attachment = null),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(20, 12, 20, bottomInset + 12),
              color: Colors.white,
              child: SizedBox(
                height: 50,
                child: FilledButton(
                  onPressed: _submitting ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppPalette.accent,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: const Color(0x992F63FF),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    AppStrings.medicalClaimSubmit,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickType() async {
    final selected = await showProfileOptions(
      context: context,
      title: AppStrings.medicalClaimTypeLabel,
      options: [for (final type in MedicalClaimType.values) type.label],
      selected: _type.label,
    );
    if (!mounted || selected == null) return;
    for (final type in MedicalClaimType.values) {
      if (type.label == selected) {
        setState(() => _type = type);
        return;
      }
    }
  }

  Future<void> _pickAttachment() async {
    if (_pickingAttachment) return;
    setState(() => _pickingAttachment = true);

    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'png', 'jpg', 'jpeg'],
        dialogTitle: AppStrings.medicalClaimAttachmentLabel,
      );
      if (files.isEmpty || !mounted) return;

      final file = files.first;
      final bytes = await file.readAsBytes();
      if (bytes.length > _maxAttachmentBytes) {
        _showMessage(AppStrings.medicalClaimAttachmentTooLarge);
        return;
      }

      final extension = (file.extension ?? '').toLowerCase();
      final attachment = MedicalClaimAttachment(
        name: file.name,
        mimeType: extension == 'pdf' ? 'application/pdf' : 'image/jpeg',
        sizeBytes: bytes.length,
        bytes: bytes,
        path: file.path,
      );

      if (!mounted) return;
      setState(() => _attachment = attachment);
    } on Object {
      if (mounted) _showMessage(AppStrings.medicalClaimAttachmentPickFailed);
    } finally {
      if (mounted) setState(() => _pickingAttachment = false);
    }
  }

  Future<void> _submit() async {
    if (_submitting) return;
    FocusScope.of(context).unfocus();

    final facility = _facility.text.trim();
    final amount = int.tryParse(_amount.text.replaceAll(RegExp(r'[^0-9]'), ''));
    final description = _description.text.trim();
    final errors = <String>{
      if (facility.isEmpty) 'facility',
      if (amount == null || amount <= 0) 'amount',
      if (description.isEmpty) 'description',
    };
    setState(() => _errors = errors);

    if (errors.isNotEmpty) {
      _showMessage(AppStrings.medicalClaimRequiredField);
      return;
    }

    setState(() => _submitting = true);
    try {
      final claim = await ref
          .read(medicalClaimsProvider.notifier)
          .add(
            type: _type,
            facility: facility,
            amount: amount!,
            description: description,
            employeeName: ref.read(profileFullNameProvider),
            employeePosition: ref.read(profilePositionProvider).isEmpty
                ? 'Karyawan'
                : ref.read(profilePositionProvider),
            attachmentName: _attachment?.name ?? '',
            attachmentIsPdf: _attachment?.isPdf ?? true,
          );
      if (!mounted) return;

      // Return the history to the new claim's month with the status filter
      // cleared so the row is visible even when the list was filtered earlier.
      ref
          .read(medicalClaimFilterProvider.notifier)
          .setMonth(DateTime(claim.submittedAt.year, claim.submittedAt.month));
      _showMessage(AppStrings.medicalClaimSubmitSuccess);
      if (context.canPop()) {
        context.pop(claim);
      } else {
        context.go(Routes.medicalClaim);
      }
    } on Object {
      if (!mounted) return;
      setState(() => _submitting = false);
      _showMessage(AppStrings.medicalClaimSaveFailed);
    }
  }

  void _clear(String field) {
    if (!_errors.contains(field)) return;
    setState(() {
      _errors = {..._errors}..remove(field);
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  static void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.medicalClaim);
    }
  }
}
