import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../data/opportunity_fixtures.dart';
import '../../domain/entities/partner.dart';
import '../../opportunity_providers.dart';
import '../widgets/opportunity_form_fields.dart';

/// "Pelanggan Baru" form opened from the Peluang draft.
///
/// The saved partner is returned as the pop result so the draft can select it
/// without reopening the picker.
class OpportunityPartnerCreatePage extends ConsumerStatefulWidget {
  const OpportunityPartnerCreatePage({super.key});

  @override
  ConsumerState<OpportunityPartnerCreatePage> createState() =>
      _OpportunityPartnerCreatePageState();
}

class _OpportunityPartnerCreatePageState
    extends ConsumerState<OpportunityPartnerCreatePage> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _code = TextEditingController();
  final TextEditingController _tax = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _address = TextEditingController();

  String? _category;
  Set<String> _errors = {};
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    _tax.dispose();
    _phone.dispose();
    _email.dispose();
    _address.dispose();
    super.dispose();
  }

  void _clear(String field) {
    if (!_errors.contains(field)) return;
    setState(() => _errors = {..._errors}..remove(field));
  }

  Future<void> _pickCategory() async {
    final value = await showOpportunityPicker(
      context: context,
      title: AppStrings.opportunityPartnerCategoryLabel,
      hint: AppStrings.opportunityPartnerCategoryHint,
      options: OpportunityFixtures.partnerCategories,
      selected: _category,
    );
    if (value == null || !mounted) return;
    setState(() {
      _category = value;
      _errors = {..._errors}..remove('category');
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();

    final name = _name.text.trim();
    final code = _code.text.trim();
    final errors = <String>{
      if (name.isEmpty) 'name',
      if (code.isEmpty) 'code',
      if (_category == null) 'category',
    };
    setState(() => _errors = errors);
    if (errors.isNotEmpty) {
      _showMessage(AppStrings.opportunityRequired);
      return;
    }

    setState(() => _saving = true);
    try {
      final partner = Partner(
        id: 'ptr-${DateTime.now().microsecondsSinceEpoch}',
        name: name,
        code: code,
        category: _category!,
        taxNumber: _tax.text.trim(),
        phone: _phone.text.trim(),
        email: _email.text.trim(),
        address: _address.text.trim(),
      );
      await ref.read(opportunityRepositoryProvider).savePartner(partner);
      if (!mounted) return;
      _leave(partner);
    } on Object {
      if (mounted) _showMessage(AppStrings.unknown);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _leave([Partner? partner]) {
    if (context.canPop()) {
      context.pop(partner);
    } else {
      context.go(Routes.opportunityCreate);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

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
        backgroundColor: Colors.white,
        body: Column(
          children: [
            AppPageHeader(
              title: AppStrings.opportunityPartnerCreateTitle,
              subtitle: AppStrings.opportunityPartnerCreateSubtitle,
              topInset: topInset,
              subtitleIndent: false,
              onBack: () => _leave(),
            ),
            Expanded(
              child: SafeArea(
                top: false,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                  children: [
                    OpportunityFormCard(
                      title: AppStrings.opportunityPartnerSectionData,
                      children: [
                        OpportunityTextField(
                          label: AppStrings.opportunityPartnerNameLabel,
                          hint: AppStrings.opportunityPartnerNameHint,
                          controller: _name,
                          isRequired: true,
                          hasError: _errors.contains('name'),
                          onChanged: (_) => _clear('name'),
                        ),
                        OpportunityTextField(
                          label: AppStrings.opportunityPartnerCodeLabel,
                          hint: AppStrings.opportunityPartnerCodeHint,
                          controller: _code,
                          isRequired: true,
                          hasError: _errors.contains('code'),
                          onChanged: (_) => _clear('code'),
                        ),
                        OpportunitySelectField(
                          label: AppStrings.opportunityPartnerCategoryLabel,
                          hint: AppStrings.opportunityPartnerCategoryHint,
                          value: _category,
                          isRequired: true,
                          hasError: _errors.contains('category'),
                          onTap: _pickCategory,
                        ),
                        OpportunityTextField(
                          label: AppStrings.opportunityPartnerTaxLabel,
                          hint: AppStrings.opportunityPartnerTaxHint,
                          controller: _tax,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    OpportunityFormCard(
                      title: AppStrings.opportunityPartnerSectionContact,
                      children: [
                        OpportunityTextField(
                          label: AppStrings.opportunityPhoneLabel,
                          hint: AppStrings.opportunityPhoneHint,
                          controller: _phone,
                          keyboardType: TextInputType.phone,
                        ),
                        OpportunityTextField(
                          label: AppStrings.opportunityEmailLabel,
                          hint: AppStrings.opportunityEmailHint,
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          textCapitalization: TextCapitalization.none,
                        ),
                        OpportunityTextField(
                          label: AppStrings.opportunityAddressLabel,
                          hint: AppStrings.opportunityAddressHint,
                          controller: _address,
                          maxLines: 3,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            OpportunityActionBar(
              isSaving: _saving,
              onCancel: () => _leave(),
              onSave: _save,
            ),
          ],
        ),
      ),
    );
  }
}
