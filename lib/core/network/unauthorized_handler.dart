/// Invoked when an authenticated request comes back `401`.
///
/// Defined in `core` as a plain callback so the network layer never imports a
/// feature. The app layer supplies the implementation (see `bootstrap.dart`).
typedef UnauthorizedHandler = Future<void> Function();
