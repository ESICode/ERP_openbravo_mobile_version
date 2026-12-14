/// Every persisted key used by the app.
///
/// Session keys are namespaced so logout can clear them by prefix.
abstract final class StorageKeys {
  static const String sessionPrefix = 'session.';
  static const String sessionUserId = 'session.userId';
  static const String sessionUsername = 'session.username';
  static const String sessionDisplayName = 'session.displayName';
  static const String sessionEmail = 'session.email';
  static const String sessionOrganization = 'session.organization';

  /// Credentials live in the platform keystore, never in preferences.
  static const String secureUsername = 'erp.username';
  static const String securePassword = 'erp.password';

  /// JWT issued by the middleware login, kept with the credentials.
  static const String secureToken = 'api.token';

  /// SQLCipher passphrase for the local database. Never cleared by logout.
  static const String databaseKey = 'db.encryptionKey';

  /// Newest-first list of files saved through the app, JSON-encoded.
  static const String downloadHistory = 'downloads.history';
}
