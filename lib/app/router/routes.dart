abstract final class Routes {
  static const String splash = '/splash';
  static const String login = '/login';

  /// Signed-in root: the dashboard.
  static const String dashboard = '/';

  /// Pushed over the dashboard, so back returns to it.
  static const String profileSegment = 'profile';
  static const String profile = '/profile';

  static const String settingsSegment = 'settings';
  static const String settings = '/settings';

  /// Public password-reset flow, reachable from login and Profil Saya.
  static const String forgotPassword = '/forgot-password';
  static const String forgotPasswordOtpSegment = 'otp';
  static const String forgotPasswordOtp =
      '$forgotPassword/$forgotPasswordOtpSegment';
  static const String forgotPasswordResetSegment = 'reset';
  static const String forgotPasswordReset =
      '$forgotPassword/$forgotPasswordResetSegment';

  /// Routes from earlier builds that no longer exist as pages.
  static const String legacyConnecting = '/connecting';
}
