import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../../../core/widgets/month_year_picker.dart';
import '../../domain/entities/payslip.dart';
import '../../payroll_providers.dart';
import '../widgets/payslip_widgets.dart';

/// Payslip history for the signed-in employee.
///
/// The page opens behind a password gate: the user must re-enter the password
/// saved at login before the history and its detail pages are visible. There is
/// no payroll endpoint yet, so the list reads the signed-in account's encrypted
/// SQLite database. The two month-year fields form an inclusive period filter.
class PayslipPage extends ConsumerStatefulWidget {
  const PayslipPage({super.key});

  @override
  ConsumerState<PayslipPage> createState() => _PayslipPageState();
}

class _PayslipPageState extends ConsumerState<PayslipPage> {
  DateTime? _start;
  DateTime? _end;

  final _password = TextEditingController();
  bool _unlocked = false;
  bool _verifying = false;
  bool _obscure = true;
  String? _passwordError;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  /// The month range, defaulting to the newest stored payslip's month.
  ({DateTime start, DateTime end}) _range(List<Payslip> payslips) {
    final fallback = payslips.isEmpty
        ? DateTime.now()
        : payslips.first.issuedAt;
    final start = _start ?? DateTime(fallback.year, fallback.month);
    final end = _end ?? start;
    final from = start.isAfter(end) ? end : start;
    final to = start.isAfter(end) ? start : end;
    return (start: from, end: to);
  }

  List<Payslip> _filtered(List<Payslip> payslips) {
    final range = _range(payslips);
    final endExclusive = DateTime(range.end.year, range.end.month + 1);

    return payslips
        .where(
          (payslip) =>
              !payslip.issuedAt.isBefore(range.start) &&
              payslip.issuedAt.isBefore(endExclusive),
        )
        .toList(growable: false);
  }

  Future<void> _pickMonth({
    required bool isStart,
    required List<Payslip> payslips,
  }) async {
    final range = _range(payslips);
    final picked = await showMonthYearPicker(
      context: context,
      initial: isStart ? range.start : range.end,
    );
    if (!mounted || picked == null) return;
    setState(() {
      if (isStart) {
        _start = picked;
      } else {
        _end = picked;
      }
    });
  }

  Future<void> _verifyPassword() async {
    if (_verifying) return;
    FocusScope.of(context).unfocus();

    final value = _password.text;
    if (value.isEmpty) {
      setState(() => _passwordError = AppStrings.payslipPasswordRequired);
      return;
    }

    setState(() {
      _verifying = true;
      _passwordError = null;
    });

    try {
      final result = await ref.read(payslipPasswordVerifierProvider)(value);
      if (!mounted) return;
      switch (result) {
        case PayslipPasswordResult.valid:
          setState(() {
            _unlocked = true;
            _verifying = false;
          });
        case PayslipPasswordResult.invalid:
          setState(() {
            _passwordError = AppStrings.payslipPasswordWrong;
            _verifying = false;
          });
        case PayslipPasswordResult.unavailable:
          setState(() {
            _passwordError = AppStrings.payslipPasswordUnavailable;
            _verifying = false;
          });
      }
    } on Object {
      if (!mounted) return;
      setState(() {
        _passwordError = AppStrings.payslipPasswordWrong;
        _verifying = false;
      });
    }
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
              title: AppStrings.payslipPageTitle,
              subtitle: AppStrings.payslipPageSubtitle,
              topInset: topInset,
              subtitleIndent: false,
              onBack: () => _back(context),
            ),
            Expanded(
              child: SafeArea(
                top: false,
                child: _unlocked ? _history(context) : _passwordGate(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _passwordGate(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return ListView(
      padding: EdgeInsets.fromLTRB(24, 26, 24, bottomInset + 28),
      children: [
        const Text(
          AppStrings.payslipPasswordTitle,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppPalette.ink,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          AppStrings.payslipPasswordBody,
          style: TextStyle(
            fontSize: 12.5,
            height: 1.55,
            color: AppPalette.muted,
          ),
        ),
        const SizedBox(height: 28),
        const Text(
          AppStrings.payslipPasswordLabel,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppPalette.ink,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _password,
          obscureText: _obscure,
          enabled: !_verifying,
          autofocus: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _verifyPassword(),
          onChanged: (_) {
            if (_passwordError != null) {
              setState(() => _passwordError = null);
            }
          },
          style: const TextStyle(fontSize: 14, color: AppPalette.ink),
          decoration: InputDecoration(
            hintText: AppStrings.payslipPasswordHint,
            hintStyle: const TextStyle(fontSize: 13.5, color: AppPalette.faint),
            prefixIcon: const Icon(
              Icons.lock_outline_rounded,
              size: 18,
              color: AppPalette.muted,
            ),
            suffixIcon: IconButton(
              onPressed: () => setState(() => _obscure = !_obscure),
              tooltip: _obscure ? 'Tampilkan password' : 'Sembunyikan password',
              icon: Icon(
                _obscure
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 19,
                color: AppPalette.muted,
              ),
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(vertical: 15),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(
                color: _passwordError == null
                    ? AppPalette.fieldBorder
                    : AppPalette.danger,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(
                color: _passwordError == null
                    ? AppPalette.accent
                    : AppPalette.danger,
              ),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppPalette.fieldBorder),
            ),
          ),
        ),
        if (_passwordError != null) ...[
          const SizedBox(height: 7),
          Text(
            _passwordError!,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: AppPalette.danger,
            ),
          ),
        ],
        const SizedBox(height: 26),
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: _verifying ? null : () => _back(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppPalette.field,
                    foregroundColor: AppPalette.ink,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    AppStrings.payslipPasswordCancel,
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: _verifying ? null : _verifyPassword,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppPalette.accent,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _verifying
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          AppStrings.payslipPasswordConfirm,
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _history(BuildContext context) {
    final payslipsAsync = ref.watch(payslipsProvider);

    return payslipsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            AppStrings.unknown,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppPalette.muted),
          ),
        ),
      ),
      data: (all) {
        final payslips = _filtered(all);
        final range = _range(all);

        return ListView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
          children: [
            PayslipFilterBar(
              start: range.start,
              end: range.end,
              onStartTap: () => _pickMonth(isStart: true, payslips: all),
              onEndTap: () => _pickMonth(isStart: false, payslips: all),
            ),
            const SizedBox(height: 17),
            const Text(
              AppStrings.payslipHistoryTitle,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppPalette.ink,
              ),
            ),
            const SizedBox(height: 12),
            if (payslips.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Text(
                    AppStrings.payslipEmpty,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: AppPalette.muted),
                  ),
                ),
              )
            else
              for (var index = 0; index < payslips.length; index++) ...[
                if (index > 0) const SizedBox(height: 14),
                PayslipCard(
                  payslip: payslips[index],
                  onTap: () => context.push(
                    Routes.payslipDetailPath(payslips[index].id),
                  ),
                ),
              ],
          ],
        );
      },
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
