import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/features/auth/presentation/data/password_reset_fixtures.dart';
import 'package:hr_app/features/auth/presentation/state/password_reset_controller.dart';

void main() {
  late DateTime now;
  late ProviderContainer container;

  PasswordResetController controller() =>
      container.read(passwordResetControllerProvider.notifier);
  PasswordResetState state() => container.read(passwordResetControllerProvider);

  setUp(() {
    now = DateTime(2026, 10, 29, 10);
    container = ProviderContainer.test(
      overrides: [passwordResetClockProvider.overrideWithValue(() => now)],
    );
  });

  test('start creates a code with the configured lifetime', () {
    controller().start(
      identifier: '  budi  ',
      origin: PasswordResetOrigin.profile,
    );

    expect(state().stage, PasswordResetStage.codeSent);
    expect(state().identifier, 'budi');
    expect(state().origin, PasswordResetOrigin.profile);
    expect(state().otpCode, PasswordResetFixtures.otpCodes.first);
    expect(state().expiresAt, now.add(PasswordResetFixtures.otpValidity));
  });

  test('accepts the matching code and rejects a wrong one', () {
    controller().start(identifier: 'budi', origin: PasswordResetOrigin.login);

    expect(controller().verify('000000'), OtpVerificationResult.incorrect);
    expect(state().failedAttempts, 1);

    expect(
      controller().verify(PasswordResetFixtures.otpCodes.first),
      OtpVerificationResult.verified,
    );
    expect(state().stage, PasswordResetStage.verified);
  });

  test('rejects an expired code', () {
    controller().start(identifier: 'budi', origin: PasswordResetOrigin.login);

    now = now.add(PasswordResetFixtures.otpValidity);

    expect(
      controller().verify(PasswordResetFixtures.otpCodes.first),
      OtpVerificationResult.expired,
    );
    expect(state().stage, PasswordResetStage.codeSent);
  });

  test('resend obeys the cooldown and invalidates the previous code', () {
    controller().start(identifier: 'budi', origin: PasswordResetOrigin.login);

    expect(controller().resend(), OtpResendResult.tooSoon);

    now = now.add(PasswordResetFixtures.resendCooldown);

    expect(controller().resend(), OtpResendResult.sent);
    expect(state().otpCode, PasswordResetFixtures.otpCodes[1]);

    expect(
      controller().verify(PasswordResetFixtures.otpCodes.first),
      OtpVerificationResult.incorrect,
    );
  });

  test('blocks verification after the maximum number of attempts', () {
    controller().start(identifier: 'budi', origin: PasswordResetOrigin.login);

    for (
      var attempt = 1;
      attempt < PasswordResetFixtures.maxAttempts;
      attempt++
    ) {
      expect(controller().verify('000000'), OtpVerificationResult.incorrect);
    }

    expect(
      controller().verify('000000'),
      OtpVerificationResult.tooManyAttempts,
    );
    expect(state().failedAttempts, PasswordResetFixtures.maxAttempts);
    expect(
      controller().verify(PasswordResetFixtures.otpCodes.first),
      OtpVerificationResult.tooManyAttempts,
    );
  });

  test('reset clears the flow', () {
    controller().start(identifier: 'budi', origin: PasswordResetOrigin.login);

    controller().reset();

    expect(state().stage, PasswordResetStage.idle);
    expect(state().otpCode, isEmpty);
    expect(state().identifier, isEmpty);
  });
}
