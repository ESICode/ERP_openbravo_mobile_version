import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/providers.dart';
import '../../../../app/router/routes.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../notifications/presentation/state/notifications_controller.dart';
import '../state/password_reset_controller.dart';

/// First step of the local password-reset flow.
///
/// The identifier is only used for the in-app simulation. Nothing is sent to
/// the ERP.
class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({required this.request, super.key});

  final PasswordResetRequest request;

  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _identifier;
  final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void initState() {
    super.initState();
    _identifier = TextEditingController(text: widget.request.identifier);
  }

  @override
  void dispose() {
    _identifier.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    ref
        .read(passwordResetControllerProvider.notifier)
        .start(
          identifier: _identifier.text.trim(),
          origin: widget.request.origin,
        );

    final code = ref.read(passwordResetControllerProvider).otpCode;
    ref.read(notificationsControllerProvider.notifier).otpSent(code: code);
    unawaited(ref.read(localNotificationServiceProvider).showOtp(code));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(AppStrings.otpSentNotification(code))),
      );

    context.push(Routes.forgotPasswordOtp);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.forgotPasswordTitle)),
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
                      Icons.lock_reset,
                      size: 52,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      AppStrings.forgotPasswordTitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      AppStrings.forgotPasswordSubtitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 28),
                    AppTextField(
                      controller: _identifier,
                      label: AppStrings.identifierLabel,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [
                        AutofillHints.username,
                        AutofillHints.email,
                      ],
                      onSubmitted: (_) => _submit(),
                      validator: (value) {
                        final identifier = value?.trim() ?? '';
                        if (identifier.isEmpty) {
                          return AppStrings.identifierRequired;
                        }
                        if (identifier.contains('@') &&
                            !_emailPattern.hasMatch(identifier)) {
                          return AppStrings.identifierInvalidEmail;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    AppButton(label: AppStrings.sendOtp, onPressed: _submit),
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
