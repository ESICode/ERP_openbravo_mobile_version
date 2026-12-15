import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../domain/entities/contact.dart';
import '../../opportunity_providers.dart';
import '../widgets/opportunity_form_fields.dart';

/// "Kontak" form opened from the Peluang draft.
///
/// [initialPartner] preselects the customer already chosen on the draft, and
/// the saved contact is returned as the pop result.
class OpportunityContactCreatePage extends ConsumerStatefulWidget {
  const OpportunityContactCreatePage({this.initialPartner, super.key});

  final String? initialPartner;

  @override
  ConsumerState<OpportunityContactCreatePage> createState() =>
      _OpportunityContactCreatePageState();
}

class _OpportunityContactCreatePageState
    extends ConsumerState<OpportunityContactCreatePage> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _position = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _email = TextEditingController();

  late String? _partner = widget.initialPartner;
  Set<String> _errors = {};
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _position.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  void _clear(String field) {
    if (!_errors.contains(field)) return;
    setState(() => _errors = {..._errors}..remove(field));
  }

  Future<void> _pickPartner() async {
    final partners = await ref.read(opportunityPartnersProvider.future);
    if (!mounted) return;

    final value = await showOpportunityPicker(
      context: context,
      title: AppStrings.opportunityContactPartnerLabel,
      hint: AppStrings.opportunityContactPartnerHint,
      options: [for (final partner in partners) partner.name],
      selected: _partner,
    );
    if (value == null || !mounted) return;
    setState(() {
      _partner = value;
      _errors = {..._errors}..remove('partner');
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();

    final name = _name.text.trim();
    final errors = <String>{
      if (name.isEmpty) 'name',
      if (_partner == null) 'partner',
    };
    setState(() => _errors = errors);
    if (errors.isNotEmpty) {
      _showMessage(AppStrings.opportunityRequired);
      return;
    }

    setState(() => _saving = true);
    try {
      final contact = Contact(
        id: 'ctc-${DateTime.now().microsecondsSinceEpoch}',
        name: name,
        partnerName: _partner!,
        position: _position.text.trim(),
        phone: _phone.text.trim(),
        email: _email.text.trim(),
      );
      await ref.read(opportunityRepositoryProvider).saveContact(contact);
      if (!mounted) return;
      _leave(contact);
    } on Object {
      if (mounted) _showMessage(AppStrings.unknown);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _leave([Contact? contact]) {
    if (context.canPop()) {
      context.pop(contact);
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
              title: AppStrings.opportunityContactCreateTitle,
              subtitle: AppStrings.opportunityContactCreateSubtitle,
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
                      title: AppStrings.opportunityContactSectionData,
                      children: [
                        OpportunityTextField(
                          label: AppStrings.opportunityContactNameLabel,
                          hint: AppStrings.opportunityContactNameHint,
                          controller: _name,
                          isRequired: true,
                          hasError: _errors.contains('name'),
                          onChanged: (_) => _clear('name'),
                        ),
                        OpportunitySelectField(
                          label: AppStrings.opportunityContactPartnerLabel,
                          hint: AppStrings.opportunityContactPartnerHint,
                          value: _partner,
                          isRequired: true,
                          hasError: _errors.contains('partner'),
                          onTap: _pickPartner,
                        ),
                        OpportunityTextField(
                          label: AppStrings.opportunityContactPositionLabel,
                          hint: AppStrings.opportunityContactPositionHint,
                          controller: _position,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    OpportunityFormCard(
                      title: AppStrings.opportunityContactSectionContact,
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
