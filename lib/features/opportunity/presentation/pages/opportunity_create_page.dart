import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../core/formatting/currency_input_formatter.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../data/opportunity_fixtures.dart';
import '../../domain/entities/contact.dart';
import '../../domain/entities/opportunity.dart';
import '../../domain/entities/partner.dart';
import '../../opportunity_providers.dart';
import '../widgets/opportunity_form_fields.dart';
import '../widgets/opportunity_widgets.dart';

/// Form for creating or editing a sales opportunity.
///
/// Saving writes to the encrypted on-device repository and pops `true` so the
/// history list or detail page knows to refresh. The customer and contact
/// fields can also create their records through the two sub-forms, which return
/// the saved entity as the pop result.
class OpportunityCreatePage extends ConsumerStatefulWidget {
  const OpportunityCreatePage({this.initialOpportunity, super.key});

  /// When set the form edits this opportunity instead of creating a new one.
  final Opportunity? initialOpportunity;

  @override
  ConsumerState<OpportunityCreatePage> createState() =>
      _OpportunityCreatePageState();
}

class _OpportunityCreatePageState extends ConsumerState<OpportunityCreatePage> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _revenue = TextEditingController();
  final TextEditingController _notes = TextEditingController();
  late final TextEditingController _document;

  String? _organization = OpportunityFixtures.organizations.first;
  String? _currency = OpportunityFixtures.currencies.first;
  DateTime? _targetDate;
  String? _partnerName;
  String? _contactName;
  String? _partnerCategory;
  String? _owner = OpportunityFixtures.owners.first;
  String? _coOwner;
  OpportunityStatus? _status;
  Set<String> _errors = {};
  bool _saving = false;

  bool get _isEditing => widget.initialOpportunity != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.initialOpportunity;
    _document = TextEditingController(text: existing?.documentNumber ?? '');
    if (existing != null) {
      _name.text = existing.name;
      _revenue.text = CurrencyAmountInputFormatter.format(
        existing.estimatedRevenue,
      );
      _notes.text = existing.notes;
      _organization = existing.organization.isEmpty
          ? OpportunityFixtures.organizations.first
          : existing.organization;
      _currency = existing.currency.isEmpty
          ? OpportunityFixtures.currencies.first
          : existing.currency;
      _targetDate = existing.targetDate;
      _partnerName = existing.partnerName.isEmpty ? null : existing.partnerName;
      _contactName = existing.contactName.isEmpty ? null : existing.contactName;
      _partnerCategory = existing.partnerCategory.isEmpty
          ? null
          : existing.partnerCategory;
      _owner = existing.owner.isEmpty ? null : existing.owner;
      _coOwner = existing.coOwner.isEmpty ? null : existing.coOwner;
      _status = existing.status;
    } else {
      _loadDocumentNumber();
    }
  }

  Future<void> _loadDocumentNumber() async {
    try {
      final number = await ref
          .read(opportunityRepositoryProvider)
          .nextDocumentNumber();
      if (!mounted) return;
      _document.text = number;
    } on Object {
      if (mounted) _showMessage(AppStrings.unknown);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _revenue.dispose();
    _notes.dispose();
    _document.dispose();
    super.dispose();
  }

  void _clear(String field) {
    if (!_errors.contains(field)) return;
    setState(() => _errors = {..._errors}..remove(field));
  }

  Future<void> _pickOrganization() async {
    final value = await showOpportunityPicker(
      context: context,
      title: AppStrings.opportunityOrganizationLabel,
      hint: AppStrings.opportunityOrganizationLabel,
      options: OpportunityFixtures.organizations,
      selected: _organization,
    );
    if (value == null || !mounted) return;
    setState(() => _organization = value);
  }

  Future<void> _pickCurrency() async {
    final value = await showOpportunityPicker(
      context: context,
      title: AppStrings.opportunityCurrencyLabel,
      hint: AppStrings.opportunityCurrencyHint,
      options: OpportunityFixtures.currencies,
      selected: _currency,
    );
    if (value == null || !mounted) return;
    setState(() {
      _currency = value;
      _errors = {..._errors}..remove('currency');
    });
  }

  Future<void> _pickTargetDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
      helpText: AppStrings.opportunityTargetDateLabel,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _targetDate = DateUtils.dateOnly(picked);
      _errors = {..._errors}..remove('target');
    });
  }

  Future<void> _pickPartner() async {
    final List<String> names;
    try {
      final partners = await ref.read(opportunityPartnersProvider.future);
      names = [for (final partner in partners) partner.name];
    } on Object {
      if (!mounted) return;
      ref.invalidate(opportunityPartnersProvider);
      _showMessage(AppStrings.unknown);
      return;
    }
    if (!mounted) return;

    final value = await showOpportunityPicker(
      context: context,
      title: AppStrings.opportunityPartnerLabel,
      hint: AppStrings.opportunityPartnerHint,
      options: names,
      selected: _partnerName,
    );
    if (value == null || !mounted) return;
    setState(() {
      if (value != _partnerName) _contactName = null;
      _partnerName = value;
      _errors = {..._errors}..remove('partner');
    });
  }

  /// Opens the Pelanggan form and selects the partner it returns.
  Future<void> _addPartner() async {
    final partner = await context.push<Partner>(
      Routes.opportunityPartnerCreate,
    );
    if (partner == null || !mounted) return;

    ref.invalidate(opportunityPartnersProvider);
    setState(() {
      _partnerName = partner.name;
      _contactName = null;
      _errors = {..._errors}
        ..remove('partner')
        ..remove('contact');
    });
  }

  Future<void> _pickContact() async {
    final List<Contact> contacts;
    try {
      contacts = await ref.read(opportunityContactsProvider.future);
    } on Object {
      if (!mounted) return;
      ref.invalidate(opportunityContactsProvider);
      _showMessage(AppStrings.unknown);
      return;
    }
    if (!mounted) return;

    final partner = _partnerName;
    final names = [
      for (final contact in contacts)
        if (partner == null || contact.partnerName == partner) contact.name,
    ];
    final value = await showOpportunityPicker(
      context: context,
      title: AppStrings.opportunityContactLabel,
      hint: AppStrings.opportunityContactHint,
      options: names,
      selected: _contactName,
      emptyLabel: partner == null
          ? AppStrings.opportunityEmpty
          : AppStrings.opportunityContactEmpty,
    );
    if (value == null || !mounted) return;

    Contact? picked;
    for (final contact in contacts) {
      if (contact.name == value) {
        picked = contact;
        break;
      }
    }
    setState(() {
      _contactName = value;
      _partnerName ??= picked?.partnerName;
      _errors = {..._errors}..remove('contact');
    });
  }

  /// Opens the Kontak form, preselecting the partner already chosen here.
  Future<void> _addContact() async {
    final contact = await context.push<Contact>(
      Routes.opportunityContactCreate,
      extra: _partnerName,
    );
    if (contact == null || !mounted) return;

    ref.invalidate(opportunityContactsProvider);
    setState(() {
      _contactName = contact.name;
      _partnerName ??= contact.partnerName;
      _errors = {..._errors}..remove('contact');
    });
  }

  Future<void> _pickPartnerCategory() async {
    final value = await showOpportunityPicker(
      context: context,
      title: AppStrings.opportunityPartnerCategoryLabel,
      hint: AppStrings.opportunityPartnerCategoryHint,
      options: OpportunityFixtures.partnerCategories,
      selected: _partnerCategory,
    );
    if (value == null || !mounted) return;
    setState(() => _partnerCategory = value);
  }

  Future<void> _pickOwner({required bool isMain}) async {
    final value = await showOpportunityPicker(
      context: context,
      title: isMain
          ? AppStrings.opportunityOwnerLabel
          : AppStrings.opportunityCoOwnerLabel,
      hint: isMain
          ? AppStrings.opportunityOwnerHint
          : AppStrings.opportunityCoOwnerHint,
      options: OpportunityFixtures.owners,
      selected: isMain ? _owner : _coOwner,
    );
    if (value == null || !mounted) return;
    setState(() {
      if (isMain) {
        _owner = value;
        _errors = {..._errors}..remove('owner');
      } else {
        _coOwner = value;
      }
    });
  }

  Future<void> _pickStatus() async {
    final value = await showOpportunityPicker(
      context: context,
      title: AppStrings.opportunityStatusLabel,
      hint: AppStrings.opportunityStatusHint,
      options: [for (final status in OpportunityStatus.values) status.label],
      selected: _status?.label,
    );
    if (value == null || !mounted) return;
    setState(() {
      _status = OpportunityStatus.values.firstWhere(
        (status) => status.label == value,
      );
      _errors = {..._errors}..remove('status');
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();

    final name = _name.text.trim();
    final errors = <String>{
      if (name.isEmpty) 'name',
      if (_currency == null) 'currency',
      if (_targetDate == null) 'target',
      if (_partnerName == null) 'partner',
      if (_contactName == null) 'contact',
      if (_owner == null) 'owner',
      if (_status == null) 'status',
    };
    setState(() => _errors = errors);
    if (errors.isNotEmpty) {
      _showMessage(AppStrings.opportunityRequired);
      return;
    }

    setState(() => _saving = true);
    try {
      final repository = ref.read(opportunityRepositoryProvider);
      final existing = widget.initialOpportunity;
      final revenue = CurrencyAmountInputFormatter.parse(_revenue.text);
      final Opportunity opportunity;
      if (existing != null) {
        opportunity = Opportunity(
          id: existing.id,
          code: existing.code,
          name: name,
          partnerName: _partnerName!,
          estimatedRevenue: revenue,
          createdAt: existing.createdAt,
          status: _status!,
          documentNumber: _document.text.trim(),
          organization: _organization ?? '',
          currency: _currency ?? '',
          targetDate: _targetDate,
          contactName: _contactName ?? '',
          partnerCategory: _partnerCategory ?? '',
          owner: _owner ?? '',
          coOwner: _coOwner ?? '',
          notes: _notes.text.trim(),
        );
        await repository.updateOpportunity(opportunity);
      } else {
        final code = await repository.nextCode();
        opportunity = Opportunity(
          id: code.toLowerCase(),
          code: code,
          name: name,
          partnerName: _partnerName!,
          estimatedRevenue: revenue,
          createdAt: DateTime.now(),
          status: _status!,
          documentNumber: _document.text.trim(),
          organization: _organization ?? '',
          currency: _currency ?? '',
          targetDate: _targetDate,
          contactName: _contactName ?? '',
          partnerCategory: _partnerCategory ?? '',
          owner: _owner ?? '',
          coOwner: _coOwner ?? '',
          notes: _notes.text.trim(),
        );
        await repository.saveOpportunity(opportunity);
      }
      if (!mounted) return;
      _leave(saved: true);
    } on Object {
      if (mounted) _showMessage(AppStrings.unknown);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _leave({bool saved = false}) {
    if (context.canPop()) {
      context.pop(saved);
    } else {
      context.go(Routes.opportunity);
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
              title: _isEditing
                  ? AppStrings.opportunityEditTitle
                  : AppStrings.opportunityCreateTitle,
              subtitle: _isEditing
                  ? AppStrings.opportunityEditSubtitle
                  : AppStrings.opportunityCreateSubtitle,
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
                      title: AppStrings.opportunitySectionMain,
                      children: [
                        OpportunityTextField(
                          label: AppStrings.opportunityNameLabel,
                          hint: AppStrings.opportunityNameHint,
                          controller: _name,
                          isRequired: true,
                          hasError: _errors.contains('name'),
                          onChanged: (_) => _clear('name'),
                        ),
                        OpportunityTextField(
                          label: AppStrings.opportunityDocumentLabel,
                          hint: AppStrings.opportunityDocumentLabel,
                          controller: _document,
                          isRequired: true,
                          readOnly: true,
                          filled: true,
                        ),
                        OpportunitySelectField(
                          label: AppStrings.opportunityOrganizationLabel,
                          hint: AppStrings.opportunityOrganizationLabel,
                          value: _organization,
                          isRequired: true,
                          onTap: _pickOrganization,
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: OpportunitySelectField(
                                label: AppStrings.opportunityCurrencyLabel,
                                hint: AppStrings.opportunityCurrencyHint,
                                value: _currency,
                                isRequired: true,
                                hasError: _errors.contains('currency'),
                                onTap: _pickCurrency,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: OpportunityDateField(
                                label: AppStrings.opportunityTargetDateLabel,
                                value: _targetDate == null
                                    ? null
                                    : AppStrings.formatDateNumeric(
                                        _targetDate!,
                                      ),
                                isRequired: true,
                                hasError: _errors.contains('target'),
                                onTap: _pickTargetDate,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    OpportunityFormCard(
                      title: AppStrings.opportunitySectionCustomer,
                      children: [
                        OpportunitySearchField(
                          label: AppStrings.opportunityPartnerLabel,
                          hint: AppStrings.opportunityPartnerHint,
                          value: _partnerName,
                          isRequired: true,
                          hasError: _errors.contains('partner'),
                          onPick: _pickPartner,
                          onAdd: _addPartner,
                        ),
                        OpportunitySearchField(
                          label: AppStrings.opportunityContactLabel,
                          hint: AppStrings.opportunityContactHint,
                          value: _contactName,
                          isRequired: true,
                          hasError: _errors.contains('contact'),
                          onPick: _pickContact,
                          onAdd: _addContact,
                        ),
                        OpportunitySelectField(
                          label: AppStrings.opportunityPartnerCategoryLabel,
                          hint: AppStrings.opportunityPartnerCategoryHint,
                          value: _partnerCategory,
                          onTap: _pickPartnerCategory,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    OpportunityFormCard(
                      title: AppStrings.opportunitySectionOwner,
                      children: [
                        OpportunitySelectField(
                          label: AppStrings.opportunityOwnerLabel,
                          hint: AppStrings.opportunityOwnerHint,
                          value: _owner,
                          isRequired: true,
                          hasError: _errors.contains('owner'),
                          onTap: () => _pickOwner(isMain: true),
                        ),
                        OpportunitySelectField(
                          label: AppStrings.opportunityCoOwnerLabel,
                          hint: AppStrings.opportunityCoOwnerHint,
                          value: _coOwner,
                          onTap: () => _pickOwner(isMain: false),
                        ),
                        OpportunitySelectField(
                          label: AppStrings.opportunityStatusLabel,
                          hint: AppStrings.opportunityStatusHint,
                          value: _status?.label,
                          isRequired: true,
                          hasError: _errors.contains('status'),
                          onTap: _pickStatus,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    OpportunityFormCard(
                      title: AppStrings.opportunitySectionOther,
                      children: [
                        OpportunityTextField(
                          label: AppStrings.opportunityEstimatedRevenue,
                          hint: AppStrings.opportunityRevenueHint,
                          controller: _revenue,
                          keyboardType: TextInputType.number,
                          inputFormatters: const [
                            CurrencyAmountInputFormatter(),
                          ],
                        ),
                        OpportunityTextField(
                          label: AppStrings.opportunityNotesLabel,
                          hint: AppStrings.opportunityNotesHint,
                          controller: _notes,
                          maxLines: 4,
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
