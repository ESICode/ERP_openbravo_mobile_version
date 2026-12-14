import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../domain/entities/employee_profile.dart';
import '../state/profile_controller.dart';
import '../widgets/profile_data_gate.dart';
import '../widgets/profile_error_dialog.dart';
import '../widgets/profile_form_card.dart';
import '../widgets/profile_info_panel.dart';
import '../widgets/profile_save_section.dart';
import '../widgets/profile_scaffold.dart';

/// Rekening bank form used for payroll disbursement.
///
/// The bank name, account number and holder come from `GET /api/profile/me`.
/// Saving stays in memory because the endpoint has no write counterpart.
class BankAccountPage extends ConsumerWidget {
  const BankAccountPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ProfileScaffold(
      title: AppStrings.bankAccount,
      subtitle: AppStrings.bankAccountSubtitle,
      body: ProfileDataGate(builder: (_) => const _BankAccountForm()),
    );
  }
}

class _BankAccountForm extends ConsumerStatefulWidget {
  const _BankAccountForm();

  @override
  ConsumerState<_BankAccountForm> createState() => _BankAccountFormState();
}

class _BankAccountFormState extends ConsumerState<_BankAccountForm> {
  late final TextEditingController _accountNumber;
  late final TextEditingController _accountHolder;
  late String _bankName;
  bool _obscureNumber = false;
  Set<String> _errors = const {};

  @override
  void initState() {
    super.initState();
    final profile = ref.read(profileControllerProvider);
    final bank = profile.bankAccount;
    _bankName = bank.bankName;
    _accountNumber = TextEditingController(text: bank.accountNumber);
    _accountHolder = TextEditingController(
      text: bank.accountHolderName.trim().isEmpty
          ? profile.personal.fullName
          : bank.accountHolderName,
    );
  }

  @override
  void dispose() {
    _accountNumber.dispose();
    _accountHolder.dispose();
    super.dispose();
  }

  void _clear(String field) {
    if (!_errors.contains(field)) return;
    setState(() => _errors = {..._errors}..remove(field));
  }

  Future<void> _pickBank() async {
    final value = await showProfileOptions(
      context: context,
      title: AppStrings.bankNameLabel,
      options: AppStrings.bankOptions,
      selected: _bankName,
    );
    if (value == null) return;
    if (!mounted) return;
    setState(() {
      _bankName = value;
      _errors = {..._errors}..remove('bankName');
    });
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();

    final errors = <String>{
      if (_bankName.trim().isEmpty) 'bankName',
      if (_accountNumber.text.trim().isEmpty) 'accountNumber',
      if (_accountHolder.text.trim().isEmpty) 'accountHolderName',
    };
    setState(() => _errors = errors);

    if (errors.isNotEmpty) {
      await showProfileSaveError(context, message: AppStrings.saveErrorBank);
      return;
    }

    ref
        .read(profileControllerProvider.notifier)
        .saveBankAccount(
          BankAccount(
            bankName: _bankName.trim(),
            accountNumber: _accountNumber.text.trim(),
            accountHolderName: _accountHolder.text.trim(),
          ),
        );

    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text(AppStrings.saveBankSuccess)));
  }

  @override
  Widget build(BuildContext context) {
    final isBankEmpty = _bankName.trim().isEmpty;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 28),
      children: [
        ProfileFormCard(
          showDividers: false,
          fieldSpacing: 14,
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
          fields: [
            ProfileValueField(
              label: AppStrings.bankNameLabel,
              value: isBankEmpty ? AppStrings.bankNameHint : _bankName,
              isPlaceholder: isBankEmpty,
              trailingIcon: Icons.keyboard_arrow_down_rounded,
              hasError: _errors.contains('bankName'),
              boxed: true,
              onTap: _pickBank,
            ),
            ProfileTextField(
              label: AppStrings.accountNumberLabel,
              controller: _accountNumber,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              hintText: AppStrings.accountNumberHint,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(20),
              ],
              obscureText: _obscureNumber,
              trailing: IconButton(
                onPressed: () =>
                    setState(() => _obscureNumber = !_obscureNumber),
                icon: Icon(
                  _obscureNumber
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                iconSize: 20,
                color: AppPalette.faint,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                highlightColor: Colors.transparent,
                splashColor: Colors.transparent,
                hoverColor: Colors.transparent,
                focusColor: Colors.transparent,
                tooltip: _obscureNumber
                    ? AppStrings.showAccountNumber
                    : AppStrings.hideAccountNumber,
              ),
              hasError: _errors.contains('accountNumber'),
              onChanged: (_) => _clear('accountNumber'),
              boxed: true,
            ),
            ProfileTextField(
              label: AppStrings.accountHolderLabel,
              controller: _accountHolder,
              textInputAction: TextInputAction.done,
              hasError: _errors.contains('accountHolderName'),
              onChanged: (_) => _clear('accountHolderName'),
              boxed: true,
            ),
          ],
          footer: const Text(
            AppStrings.accountHolderNote,
            style: TextStyle(
              color: AppPalette.muted,
              fontSize: 12.5,
              height: 1.5,
            ),
          ),
        ),
        const SizedBox(height: 18),
        const ProfileInfoPanel(
          title: AppStrings.bankPrivacyTitle,
          body: AppStrings.bankPrivacyBody,
        ),
        const SizedBox(height: 18),
        ProfileSaveSection(
          label: AppStrings.saveBank,
          note: null,
          onPressed: _save,
        ),
      ],
    );
  }
}
