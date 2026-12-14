import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../domain/entities/employee_profile.dart';
import '../state/profile_controller.dart';
import '../utils/profile_input_rules.dart';
import '../widgets/profile_data_gate.dart';
import '../widgets/profile_error_dialog.dart';
import '../widgets/profile_form_card.dart';
import '../widgets/profile_save_section.dart';
import '../widgets/profile_scaffold.dart';

/// Kontak & alamat pribadi form.
///
/// The page waits for `GET /api/profile/me`; the company email, phone and
/// domicile address come from the API, while the personal email and KTP address
/// stay local because the endpoint does not return them.
class ContactAddressPage extends ConsumerWidget {
  const ContactAddressPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ProfileScaffold(
      title: AppStrings.contactAddress,
      subtitle: AppStrings.contactAddressSubtitle,
      body: ProfileDataGate(builder: (_) => const _ContactAddressForm()),
    );
  }
}

class _ContactAddressForm extends ConsumerStatefulWidget {
  const _ContactAddressForm();

  @override
  ConsumerState<_ContactAddressForm> createState() =>
      _ContactAddressFormState();
}

class _ContactAddressFormState extends ConsumerState<_ContactAddressForm> {
  late final TextEditingController _companyEmail;
  late final TextEditingController _personalEmail;
  late final TextEditingController _phone;
  late final TextEditingController _ktpAddress;
  late final TextEditingController _domicileAddress;
  Set<String> _errors = const {};

  @override
  void initState() {
    super.initState();
    final contact = ref.read(profileControllerProvider).contact;
    _companyEmail = TextEditingController(text: contact.companyEmail);
    _personalEmail = TextEditingController(text: contact.personalEmail);
    _phone = TextEditingController(text: contact.phone);
    _ktpAddress = TextEditingController(text: contact.ktpAddress);
    _domicileAddress = TextEditingController(text: contact.domicileAddress);
  }

  @override
  void dispose() {
    _companyEmail.dispose();
    _personalEmail.dispose();
    _phone.dispose();
    _ktpAddress.dispose();
    _domicileAddress.dispose();
    super.dispose();
  }

  void _clear(String field) {
    if (!_errors.contains(field)) return;
    setState(() => _errors = {..._errors}..remove(field));
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();

    final phone = _phone.text.trim();
    final errors = <String>{
      if (_companyEmail.text.trim().isEmpty) 'companyEmail',
      if (_personalEmail.text.trim().isEmpty) 'personalEmail',
      if (phone.isEmpty || !ProfileInputRules.isDigits(phone)) 'phone',
      if (_ktpAddress.text.trim().isEmpty) 'ktpAddress',
      if (_domicileAddress.text.trim().isEmpty) 'domicileAddress',
    };
    setState(() => _errors = errors);

    if (errors.isNotEmpty) {
      await showProfileSaveError(context, message: AppStrings.saveErrorContact);
      return;
    }

    ref
        .read(profileControllerProvider.notifier)
        .saveContact(
          ContactAddress(
            companyEmail: _companyEmail.text.trim(),
            personalEmail: _personalEmail.text.trim(),
            phone: _phone.text.trim(),
            ktpAddress: _ktpAddress.text.trim(),
            domicileAddress: _domicileAddress.text.trim(),
          ),
        );

    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text(AppStrings.saveSuccess)));
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 28),
      children: [
        ProfileFormCard(
          fields: [
            ProfileTextField(
              label: AppStrings.companyEmailLabel,
              controller: _companyEmail,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              hasError: _errors.contains('companyEmail'),
              onChanged: (_) => _clear('companyEmail'),
            ),
            ProfileTextField(
              label: AppStrings.personalEmailLabel,
              controller: _personalEmail,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              hasError: _errors.contains('personalEmail'),
              onChanged: (_) => _clear('personalEmail'),
            ),
            ProfileTextField(
              label: AppStrings.phoneLabel,
              controller: _phone,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              inputFormatters: ProfileInputRules.phoneFormatters,
              hasError: _errors.contains('phone'),
              errorText: _phone.text.trim().isEmpty
                  ? null
                  : AppStrings.phoneDigitsOnly,
              onChanged: (_) => _clear('phone'),
            ),
            ProfileTextField(
              label: AppStrings.ktpAddressLabel,
              controller: _ktpAddress,
              keyboardType: TextInputType.streetAddress,
              minLines: 1,
              maxLines: 3,
              hasError: _errors.contains('ktpAddress'),
              onChanged: (_) => _clear('ktpAddress'),
            ),
            ProfileTextField(
              label: AppStrings.domicileAddressLabel,
              controller: _domicileAddress,
              keyboardType: TextInputType.streetAddress,
              minLines: 1,
              maxLines: 3,
              hasError: _errors.contains('domicileAddress'),
              onChanged: (_) => _clear('domicileAddress'),
            ),
          ],
        ),
        ProfileSaveSection(onPressed: _save),
      ],
    );
  }
}
