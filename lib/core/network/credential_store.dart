import 'dart:convert';

/// Holds the credentials used by the auth interceptor.
///
/// Kept in memory on purpose: the copy at rest lives in secure storage and is
/// read once at startup, in the background. A mutable holder is acceptable here
/// because it is infrastructure state, not UI state, and every read is a single
/// field access on the request path.
class CredentialStore {
  String? _username;
  String? _password;
  Future<void> _ready = Future<void>.value();

  /// Completes when the credentials saved at startup have been read.
  ///
  /// The read happens off the critical path so the first frame is not delayed
  /// by the Android Keystore. `AuthInterceptor` awaits this before attaching
  /// the header, which keeps that optimisation invisible to the request path.
  Future<void> get ready => _ready;

  /// Registers the in-flight startup read. A failed read must not leave
  /// [ready] pending forever, so errors are converted into a completed future;
  /// the reader itself is responsible for logging them.
  void awaitStartupLoad(Future<void> loading) {
    _ready = loading.catchError((Object _) {});
  }

  bool get hasCredentials => _username != null && _password != null;

  String? get username => _username;

  void set({required String username, required String password}) {
    _username = username;
    _password = password;
  }

  void clear() {
    _username = null;
    _password = null;
  }

  String? get basicHeader {
    if (!hasCredentials) return null;
    final raw = '$_username:$_password';
    return 'Basic ${base64Encode(utf8.encode(raw))}';
  }

  static String basicHeaderFor(String username, String password) =>
      'Basic ${base64Encode(utf8.encode('$username:$password'))}';
}
