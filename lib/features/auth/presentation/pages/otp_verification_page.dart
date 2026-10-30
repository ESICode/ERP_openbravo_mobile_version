import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/providers.dart';
import '../../../../app/router/routes.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../notifications/presentation/state/notifications_controller.dart';
import '../data/password_reset_fixtures.dart';
import '../state/password_reset_controller.dart';

/// Second step: verifies the simulated OTP.
class OtpVerificationPage extends ConsumerStatefulWidget {
  const OtpVerificationPage({super.key});

  @override
  ConsumerState<OtpVerificationPage> createState() =>
      _OtpVerificationPageState();
}

class _OtpVerificationPageState extends ConsumerState<OtpVerificationPage> {
  final _formKey = GlobalKey<FormState>();
  final _otp = TextEditingController();
  Timer? _ticker;
  String? _errorMessage;
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();
    // Rebuild once a second so the validity and resend countdowns stay live.
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _otp.dispose();
    super.dispose();
  }

  void _clearError() {
    if (_errorMessage == null) return;
    setState(() => _errorMessage = null);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _verify() {
    if (_isNavigating) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    final result = ref
        .read(passwordResetControllerProvider.notifier)
        .verify(_otp.text);

    switch (result) {
      case OtpVerificationResult.verified:
        _isNavigating = true;
        context.pushReplacement(Routes.forgotPasswordReset);
      case OtpVerificationResult.incorrect:
        setState(() => _errorMessage = AppStrings.otpInvalid);
      case OtpVerificationResult.expired:
        setState(() => _errorMessage = AppStrings.otpExpired);
      case OtpVerificationResult.tooManyAttempts:
        setState(() => _errorMessage = AppStrings.otpTooManyAttempts);
      case OtpVerificationResult.noActiveRequest:
        _showMessage(AppStrings.otpNoActiveRequest);
        context.go(Routes.forgotPassword);
    }
  }

  void _resend() {
    final result = ref.read(passwordResetControllerProvider.notifier).resend();

    switch (result) {
      case OtpResendResult.sent:
        _otp.clear();
        setState(() => _errorMessage = null);
        final code = ref.read(passwordResetControllerProvider).otpCode;
        ref
            .read(notificationsControllerProvider.notifier)
            .otpResent(code: code);
        unawaited(
          ref.read(localNotificationServiceProvider).showOtpResent(code),
        );
        _showMessage(AppStrings.otpResentNotification(code));
      case OtpResendResult.tooSoon:
        final wait = ref
            .read(passwordResetControllerProvider)
            .resendWaitAt(ref.read(passwordResetClockProvider)());
        final seconds = (wait.inMilliseconds / 1000).ceil();
        _showMessage(AppStrings.resendOtpIn(seconds));
      case OtpResendResult.noActiveRequest:
        _showMessage(AppStrings.otpNoActiveRequest);
        context.go(Routes.forgotPassword);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final state = ref.watch(passwordResetControllerProvider);

    // The router guard normally prevents this; it only covers the frame while
    // a redirect is being resolved.
    if (state.stage != PasswordResetStage.codeSent) {
      return const Scaffold(body: SizedBox.expand());
    }

    final now = ref.read(passwordResetClockProvider)();
    final expired = state.isExpiredAt(now);
    final remaining = state.remainingAt(now);
    final resendWait = state.resendWaitAt(now);
    final canResend = state.canResendAt(now);
    final resendSeconds = (resendWait.inMilliseconds / 1000).ceil();

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.otpTitle)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      Icons.verified_user_outlined,
                      size: 52,
                      color: colors.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      AppStrings.otpTitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      AppStrings.otpSubtitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      AppStrings.otpSentTo(state.identifier),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: colors.primaryContainer,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.science_outlined,
                                size: 18,
                                color: colors.onPrimaryContainer,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                AppStrings.otpSimulationTitle,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: colors.onPrimaryContainer,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            AppStrings.otpSimulationCode(state.otpCode),
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: colors.onPrimaryContainer,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            AppStrings.otpValidityHint(
                              PasswordResetFixtures.otpValidity.inMinutes,
                            ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onPrimaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          expired
                              ? Icons.timer_off_outlined
                              : Icons.timer_outlined,
                          size: 18,
                          color: expired
                              ? colors.error
                              : colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          expired
                              ? AppStrings.otpCodeExpired
                              : AppStrings.otpExpiresIn(
                                  AppStrings.formatCountdown(remaining),
                                ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: expired
                                ? colors.error
                                : colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    AppTextField(
                      controller: _otp,
                      label: AppStrings.otpLabel,
                      hint: AppStrings.otpHint,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      textAlign: TextAlign.center,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(
                          PasswordResetFixtures.otpLength,
                        ),
                      ],
                      style: theme.textTheme.titleLarge?.copyWith(
                        letterSpacing: 8,
                        fontWeight: FontWeight.w600,
                      ),
                      onChanged: (_) => _clearError(),
                      onSubmitted: (_) => _verify(),
                      validator: (value) =>
                          (value == null ||
                              value.trim().length !=
                                  PasswordResetFixtures.otpLength)
                          ? AppStrings.otpRequired
                          : null,
                    ),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 12),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.error,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    AppButton(label: AppStrings.verifyOtp, onPressed: _verify),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: canResend ? _resend : null,
                      child: Text(
                        canResend
                            ? AppStrings.resendOtp
                            : AppStrings.resendOtpIn(resendSeconds),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
