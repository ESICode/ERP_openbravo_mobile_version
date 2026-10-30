/// Local simulation values for the password-reset flow.
///
/// There is no reset endpoint yet. The OTP is deliberately typed Dart data so
/// the flow can be demoed offline and later replaced by a real service without
/// changing the screens.
abstract final class PasswordResetFixtures {
  /// Rotated on every resend; the previous code stops working immediately.
  static const List<String> otpCodes = ['246810', '135790', '802468'];

  static const int otpLength = 6;

  /// Five minutes is the common OTP lifetime recommended by authentication
  /// guidance: long enough for a slow message, short enough to limit reuse.
  static const Duration otpValidity = Duration(minutes: 5);

  static const Duration resendCooldown = Duration(seconds: 30);

  static const int maxAttempts = 5;
}
