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
  String? _token;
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

  /// JWT issued by the middleware login (`POST /api/auth/login`).
  ///
  /// Requests on the middleware host use it; the Openbravo ERP keeps using the
  /// Basic header below.
  String? get token => _token;

  bool get hasToken => _token != null && _token!.isNotEmpty;

  void setToken(String? token) {
    _token = token == null || token.isEmpty ? null : token;
  }

  /// Checks the password currently held for the Basic-auth header.
  ///
  /// Always `false` when the app runs in session mode, because no password is
  /// kept in that mode.
  bool matchesPassword(String password) =>
      _password != null && _password == password;

  void set({required String username, required String password}) {
    _username = username;
    _password = password;
  }

  void clear() {
    _username = null;
    _password = null;
    _token = null;
  }

  String? get basicHeader {
    if (!hasCredentials) return null;
    final raw = '$_username:$_password';
    return 'Basic ${base64Encode(utf8.encode(raw))}';
  }

  String? get bearerHeader => hasToken ? 'Bearer $_token' : null;

  static String basicHeaderFor(String username, String password) =>
      'Basic ${base64Encode(utf8.encode('$username:$password'))}';
}
