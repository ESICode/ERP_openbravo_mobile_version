/// Every persisted key used by the app.
///
/// Session keys are namespaced so logout can clear them by prefix without
/// throwing away the user's theme or language.
abstract final class StorageKeys {
  static const String sessionPrefix = 'session.';
  static const String sessionUserId = 'session.userId';
  static const String sessionUsername = 'session.username';
  static const String sessionDisplayName = 'session.displayName';
  static const String sessionOrganization = 'session.organization';

  static const String prefPrefix = 'pref.';
  static const String prefThemeMode = 'pref.themeMode';

  /// Credentials live in the platform keystore, never in preferences.
  static const String secureUsername = 'erp.username';
  static const String securePassword = 'erp.password';
}
