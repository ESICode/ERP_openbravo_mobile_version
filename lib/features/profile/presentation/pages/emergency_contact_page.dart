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

/// Kontak darurat form.
///
/// The API has no emergency-contact fields, so this form keeps its in-memory
/// values; it still waits for the profile load to keep every profile screen on
/// the same loading contract.
class EmergencyContactPage extends ConsumerWidget {
  const EmergencyContactPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ProfileScaffold(
      title: AppStrings.emergencyContact,
      subtitle: AppStrings.emergencyContactSubtitle,
      body: ProfileDataGate(builder: (_) => const _EmergencyContactForm()),
    );
  }
}

class _EmergencyContactForm extends ConsumerStatefulWidget {
  const _EmergencyContactForm();

  @override
  ConsumerState<_EmergencyContactForm> createState() =>
      _EmergencyContactFormState();
}

class _EmergencyContactFormState extends ConsumerState<_EmergencyContactForm> {
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _address;
  late String _relationship;
  Set<String> _errors = const {};

  @override
  void initState() {
    super.initState();
    final emergency = ref.read(profileControllerProvider).emergency;
    _name = TextEditingController(text: emergency.name);
    _phone = TextEditingController(text: emergency.phone);
    _address = TextEditingController(text: emergency.address);
    _relationship = emergency.relationship;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  void _clear(String field) {
    if (!_errors.contains(field)) return;
    setState(() => _errors = {..._errors}..remove(field));
  }

  Future<void> _pickRelationship() async {
    final value = await showProfileOptions(
      context: context,
      title: AppStrings.emergencyRelationLabel,
      options: AppStrings.relationshipOptions,
      selected: _relationship,
    );
    if (value == null) return;
    if (!mounted) return;
    setState(() {
      _relationship = value;
      _errors = {..._errors}..remove('relationship');
    });
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();

    final name = _name.text.trim();
    final phone = _phone.text.trim();
    final errors = <String>{
      if (name.isEmpty || !ProfileInputRules.isName(name)) 'name',
      if (phone.isEmpty || !ProfileInputRules.isDigits(phone)) 'phone',
      if (_relationship.trim().isEmpty) 'relationship',
      if (_address.text.trim().isEmpty) 'address',
    };
    setState(() => _errors = errors);

    if (errors.isNotEmpty) {
      await showProfileSaveError(
        context,
        message: AppStrings.saveErrorEmergency,
      );
      return;
    }

    ref
        .read(profileControllerProvider.notifier)
        .saveEmergency(
          EmergencyContact(
            name: _name.text.trim(),
            phone: _phone.text.trim(),
            relationship: _relationship,
            address: _address.text.trim(),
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
              label: AppStrings.emergencyNameLabel,
              controller: _name,
              keyboardType: TextInputType.name,
              textInputAction: TextInputAction.next,
              inputFormatters: ProfileInputRules.nameFormatters,
              hasError: _errors.contains('name'),
              errorText: _name.text.trim().isEmpty
                  ? null
                  : AppStrings.nameLettersOnly,
              onChanged: (_) => _clear('name'),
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
            ProfileValueField(
              label: AppStrings.emergencyRelationLabel,
              value: _relationship,
              hasError: _errors.contains('relationship'),
              onTap: _pickRelationship,
            ),
            ProfileTextField(
              label: AppStrings.domicileAddressLabel,
              controller: _address,
              keyboardType: TextInputType.streetAddress,
              minLines: 1,
              maxLines: 3,
              hasError: _errors.contains('address'),
              onChanged: (_) => _clear('address'),
            ),
          ],
        ),
        ProfileSaveSection(onPressed: _save),
      ],
    );
  }
}
