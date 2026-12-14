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

/// Data pribadi form.
///
/// All ten fields are editable. The page waits for `GET /api/profile/me`; the
/// name, email and user ID start from the signed-in session and are replaced by
/// the employee record. Saving commits them to [ProfileController] for the rest
/// of the app session, because the endpoint has no write counterpart.
class PersonalDataPage extends ConsumerWidget {
  const PersonalDataPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ProfileScaffold(
      title: AppStrings.personalData,
      subtitle: AppStrings.personalDataSubtitle,
      body: ProfileDataGate(builder: (_) => const _PersonalDataForm()),
    );
  }
}

class _PersonalDataForm extends ConsumerStatefulWidget {
  const _PersonalDataForm();

  @override
  ConsumerState<_PersonalDataForm> createState() => _PersonalDataFormState();
}

class _PersonalDataFormState extends ConsumerState<_PersonalDataForm> {
  late final TextEditingController _fullName;
  late final TextEditingController _email;
  late final TextEditingController _userId;
  late final TextEditingController _nik;
  late final TextEditingController _npwp;
  late final TextEditingController _birthPlace;
  DateTime? _birthDate;
  late String _gender;
  late String _religion;
  late String _bloodType;
  Set<String> _errors = const {};

  @override
  void initState() {
    super.initState();
    final personal = ref.read(profileControllerProvider).personal;
    _fullName = TextEditingController(text: personal.fullName);
    _email = TextEditingController(text: personal.email);
    _userId = TextEditingController(text: personal.userId);
    _nik = TextEditingController(text: personal.nik);
    _npwp = TextEditingController(text: personal.npwp);
    _birthPlace = TextEditingController(text: personal.birthPlace);
    _birthDate = personal.birthDate;
    _gender = personal.gender;
    _religion = personal.religion;
    _bloodType = personal.bloodType;
  }

  @override
  void dispose() {
    _fullName.dispose();
    _email.dispose();
    _userId.dispose();
    _nik.dispose();
    _npwp.dispose();
    _birthPlace.dispose();
    super.dispose();
  }

  void _clear(String field) {
    if (!_errors.contains(field)) return;
    setState(() => _errors = {..._errors}..remove(field));
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(2000),
      firstDate: DateTime(1940),
      lastDate: now,
      helpText: AppStrings.birthDateLabel,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _birthDate = DateUtils.dateOnly(picked);
      _errors = {..._errors}..remove('birthDate');
    });
  }

  Future<void> _pickOption({
    required String field,
    required String title,
    required List<String> options,
    required String selected,
    required ValueChanged<String> onSelected,
  }) async {
    final value = await showProfileOptions(
      context: context,
      title: title,
      options: options,
      selected: selected,
    );
    if (value == null || !mounted) return;
    setState(() {
      onSelected(value);
      _errors = {..._errors}..remove(field);
    });
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();

    final fullName = _fullName.text.trim();
    final email = _email.text.trim();
    final userId = _userId.text.trim();
    final nik = _nik.text.trim();
    final npwp = _npwp.text.trim();
    final birthPlace = _birthPlace.text.trim();

    final errors = <String>{
      if (fullName.isEmpty || !ProfileInputRules.isName(fullName)) 'fullName',
      if (email.isEmpty) 'email',
      if (userId.isEmpty) 'userId',
      if (nik.isEmpty || !ProfileInputRules.isDigits(nik)) 'nik',
      if (npwp.isEmpty || !ProfileInputRules.isDigits(npwp)) 'npwp',
      if (birthPlace.isEmpty) 'birthPlace',
      if (_birthDate == null) 'birthDate',
      if (_gender.trim().isEmpty) 'gender',
      if (_religion.trim().isEmpty) 'religion',
      if (_bloodType.trim().isEmpty) 'bloodType',
    };
    setState(() => _errors = errors);

    if (errors.isNotEmpty) {
      await showProfileSaveError(
        context,
        message: AppStrings.saveErrorPersonal,
      );
      return;
    }

    ref
        .read(profileControllerProvider.notifier)
        .savePersonal(
          PersonalData(
            fullName: fullName,
            email: email,
            userId: userId,
            nik: nik,
            npwp: npwp,
            birthPlace: birthPlace,
            birthDate: _birthDate,
            gender: _gender,
            religion: _religion,
            bloodType: _bloodType,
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
              label: AppStrings.fullNameLabel,
              controller: _fullName,
              textInputAction: TextInputAction.next,
              inputFormatters: ProfileInputRules.nameFormatters,
              hasError: _errors.contains('fullName'),
              errorText: _fullName.text.trim().isEmpty
                  ? null
                  : AppStrings.nameLettersOnly,
              onChanged: (_) => _clear('fullName'),
            ),
            ProfileTextField(
              label: AppStrings.accountEmailLabel,
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              hasError: _errors.contains('email'),
              onChanged: (_) => _clear('email'),
            ),
            ProfileTextField(
              label: AppStrings.userIdLabel,
              controller: _userId,
              textInputAction: TextInputAction.next,
              hasError: _errors.contains('userId'),
              onChanged: (_) => _clear('userId'),
            ),
            ProfileTextField(
              label: AppStrings.nikLabel,
              controller: _nik,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              inputFormatters: ProfileInputRules.identityNumberFormatters,
              hasError: _errors.contains('nik'),
              onChanged: (_) => _clear('nik'),
            ),
            ProfileTextField(
              label: AppStrings.npwpLabel,
              controller: _npwp,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              inputFormatters: ProfileInputRules.identityNumberFormatters,
              hasError: _errors.contains('npwp'),
              errorText: _npwp.text.trim().isEmpty
                  ? null
                  : AppStrings.npwpDigitsOnly,
              onChanged: (_) => _clear('npwp'),
            ),
            ProfileTextField(
              label: AppStrings.birthPlaceLabel,
              controller: _birthPlace,
              textInputAction: TextInputAction.done,
              hasError: _errors.contains('birthPlace'),
              onChanged: (_) => _clear('birthPlace'),
            ),
            ProfileValueField(
              label: AppStrings.birthDateLabel,
              value: _birthDate == null
                  ? AppStrings.selectDate
                  : AppStrings.formatDate(_birthDate!),
              isPlaceholder: _birthDate == null,
              trailingIcon: Icons.calendar_today_outlined,
              hasError: _errors.contains('birthDate'),
              onTap: _pickBirthDate,
            ),
            ProfileValueField(
              label: AppStrings.genderLabel,
              value: _gender.trim().isEmpty ? AppStrings.notFilled : _gender,
              isPlaceholder: _gender.trim().isEmpty,
              trailingIcon: Icons.expand_more_rounded,
              hasError: _errors.contains('gender'),
              onTap: () => _pickOption(
                field: 'gender',
                title: AppStrings.genderLabel,
                options: AppStrings.genderOptions,
                selected: _gender,
                onSelected: (value) => _gender = value,
              ),
            ),
            ProfileValueField(
              label: AppStrings.religionLabel,
              value: _religion.trim().isEmpty
                  ? AppStrings.notFilled
                  : _religion,
              isPlaceholder: _religion.trim().isEmpty,
              trailingIcon: Icons.expand_more_rounded,
              hasError: _errors.contains('religion'),
              onTap: () => _pickOption(
                field: 'religion',
                title: AppStrings.religionLabel,
                options: AppStrings.religionOptions,
                selected: _religion,
                onSelected: (value) => _religion = value,
              ),
            ),
            ProfileValueField(
              label: AppStrings.bloodTypeLabel,
              value: _bloodType.trim().isEmpty
                  ? AppStrings.notFilled
                  : _bloodType,
              isPlaceholder: _bloodType.trim().isEmpty,
              trailingIcon: Icons.expand_more_rounded,
              hasError: _errors.contains('bloodType'),
              onTap: () => _pickOption(
                field: 'bloodType',
                title: AppStrings.bloodTypeLabel,
                options: AppStrings.bloodTypeOptions,
                selected: _bloodType,
                onSelected: (value) => _bloodType = value,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        ProfileSaveSection(onPressed: _save, note: null),
      ],
    );
  }
}
