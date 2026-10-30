import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/password_reset_fixtures.dart';

/// Where the reset flow was opened from. It decides where the success action
/// sends the user afterwards.
enum PasswordResetOrigin { login, profile }

enum PasswordResetStage { idle, codeSent, verified }

enum OtpResendResult { sent, tooSoon, noActiveRequest }

enum OtpVerificationResult {
  verified,
  incorrect,
  expired,
  tooManyAttempts,
  noActiveRequest,
}

/// Typed route payload for opening the reset flow with a prefilled identifier.
class PasswordResetRequest {
  const PasswordResetRequest({required this.origin, this.identifier = ''});

  final PasswordResetOrigin origin;
  final String identifier;
}

/// Immutable state of one password-reset attempt.
///
/// The new password is never stored here: the reset is local-only and does not
/// touch the ERP or the saved credentials.
class PasswordResetState {
  const PasswordResetState({
    this.stage = PasswordResetStage.idle,
    this.origin = PasswordResetOrigin.login,
    this.identifier = '',
    this.otpCode = '',
    this.expiresAt,
    this.resendAvailableAt,
    this.failedAttempts = 0,
    this.codeIndex = 0,
  });

  final PasswordResetStage stage;
  final PasswordResetOrigin origin;
  final String identifier;
  final String otpCode;
  final DateTime? expiresAt;
  final DateTime? resendAvailableAt;
  final int failedAttempts;
  final int codeIndex;

  bool isExpiredAt(DateTime now) =>
      expiresAt == null || !now.isBefore(expiresAt!);

  bool canResendAt(DateTime now) =>
      resendAvailableAt == null || !now.isBefore(resendAvailableAt!);

  Duration remainingAt(DateTime now) {
    final expires = expiresAt;
    if (expires == null) return Duration.zero;
    final remaining = expires.difference(now);
    return remaining.isNegative ? Duration.zero : remaining;
  }

  Duration resendWaitAt(DateTime now) {
    final available = resendAvailableAt;
    if (available == null) return Duration.zero;
    final remaining = available.difference(now);
    return remaining.isNegative ? Duration.zero : remaining;
  }

  PasswordResetState copyWith({
    PasswordResetStage? stage,
    PasswordResetOrigin? origin,
    String? identifier,
    String? otpCode,
    DateTime? expiresAt,
    DateTime? resendAvailableAt,
    int? failedAttempts,
    int? codeIndex,
  }) {
    return PasswordResetState(
      stage: stage ?? this.stage,
      origin: origin ?? this.origin,
      identifier: identifier ?? this.identifier,
      otpCode: otpCode ?? this.otpCode,
      expiresAt: expiresAt ?? this.expiresAt,
      resendAvailableAt: resendAvailableAt ?? this.resendAvailableAt,
      failedAttempts: failedAttempts ?? this.failedAttempts,
      codeIndex: codeIndex ?? this.codeIndex,
    );
  }
}

/// Clock indirection so OTP expiry can be tested without waiting.
final passwordResetClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

final passwordResetControllerProvider =
    NotifierProvider<PasswordResetController, PasswordResetState>(
      PasswordResetController.new,
    );

/// Owns the local password-reset flow.
///
/// Only the OTP is simulated; no password, OTP or identifier is sent to the
/// server, and the ERP password is never changed.
class PasswordResetController extends Notifier<PasswordResetState> {
  DateTime _now() => ref.read(passwordResetClockProvider)();

  @override
  PasswordResetState build() => const PasswordResetState();

  /// Starts a fresh attempt. Called by the identifier form before navigating to
  /// the OTP page.
  void start({
    required String identifier,
    required PasswordResetOrigin origin,
  }) {
    final now = _now();
    state = PasswordResetState(
      stage: PasswordResetStage.codeSent,
      origin: origin,
      identifier: identifier.trim(),
      otpCode: PasswordResetFixtures.otpCodes.first,
      expiresAt: now.add(PasswordResetFixtures.otpValidity),
      resendAvailableAt: now.add(PasswordResetFixtures.resendCooldown),
      codeIndex: 0,
    );
  }

  /// Rotates to the next fixture code, invalidating the previous one.
  OtpResendResult resend() {
    if (state.stage != PasswordResetStage.codeSent) {
      return OtpResendResult.noActiveRequest;
    }

    final now = _now();
    if (!state.canResendAt(now)) return OtpResendResult.tooSoon;

    final nextIndex =
        (state.codeIndex + 1) % PasswordResetFixtures.otpCodes.length;
    state = state.copyWith(
      otpCode: PasswordResetFixtures.otpCodes[nextIndex],
      expiresAt: now.add(PasswordResetFixtures.otpValidity),
      resendAvailableAt: now.add(PasswordResetFixtures.resendCooldown),
      failedAttempts: 0,
      codeIndex: nextIndex,
    );
    return OtpResendResult.sent;
  }

  OtpVerificationResult verify(String input) {
    if (state.stage == PasswordResetStage.verified) {
      return OtpVerificationResult.verified;
    }
    if (state.stage != PasswordResetStage.codeSent) {
      return OtpVerificationResult.noActiveRequest;
    }

    final now = _now();
    if (state.isExpiredAt(now)) return OtpVerificationResult.expired;
    if (state.failedAttempts >= PasswordResetFixtures.maxAttempts) {
      return OtpVerificationResult.tooManyAttempts;
    }

    if (input.trim() == state.otpCode) {
      state = state.copyWith(stage: PasswordResetStage.verified);
      return OtpVerificationResult.verified;
    }

    final attempts = state.failedAttempts + 1;
    state = state.copyWith(failedAttempts: attempts);
    return attempts >= PasswordResetFixtures.maxAttempts
        ? OtpVerificationResult.tooManyAttempts
        : OtpVerificationResult.incorrect;
  }

  /// Clears the flow. Called when the user leaves it or after a successful
  /// reset.
  void reset() {
    state = const PasswordResetState();
  }
}
