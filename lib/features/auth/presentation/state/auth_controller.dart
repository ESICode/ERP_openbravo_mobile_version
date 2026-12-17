import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/error/errors.dart';
import '../../../../core/logging/app_log.dart';
import '../../auth_providers.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/usecases/login.dart';
import '../../domain/usecases/logout.dart';
import '../../domain/usecases/restore_session.dart';

/// Owns the authentication lifecycle.
///
/// `null` means "signed out"; a value means "signed in". Loading is only used
/// during a login attempt, because the restored session is awaited during
/// bootstrap and is therefore already resolved when the first frame renders.
class AuthController extends AsyncNotifier<AuthSession?> {
  /// A stuck platform channel (preferences, keystore) must not leave the app
  /// spinning on the splash screen forever. Falling back to "signed out" makes
  /// the login screen reachable again.
  static const Duration _restoreTimeout = Duration(seconds: 8);

  @override
  Future<AuthSession?> build() async {
    final repository = ref.read(authRepositoryProvider);
    final session = await RestoreSession(
      repository,
    )().timeout(_restoreTimeout, onTimeout: () => null);
    await _bindAccount(session?.userId);
    return session;
  }

  /// Points the encrypted SQLite layer at the signed-in account's own file.
  Future<void> _bindAccount(String? userId) async {
    try {
      await ref.read(appDatabaseProvider).switchAccount(userId);
    } on Object catch (error, stackTrace) {
      // Storage wiring must never block sign-in or sign-out.
      AppLog.of('auth').warning('account database switch failed', error, stackTrace);
    }
  }

  Future<bool> login({
    required String username,
    required String password,
  }) async {
    state = const AsyncLoading();
    try {
      final repository = ref.read(authRepositoryProvider);
      final session = await Login(repository)(
        username: username,
        password: password,
      );
      await _bindAccount(session.userId);
      state = AsyncData(session);
      return true;
    } on Failure catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      return false;
    } on Object catch (error, stackTrace) {
      // Anything not mapped (a storage plugin failure, a malformed payload)
      // must still release the spinner.
      AppLog.of('auth').warning('login failed', error, stackTrace);
      state = AsyncError(const UnknownFailure(), stackTrace);
      return false;
    }
  }

  /// Re-checks a restored session without blocking the UI.
  ///
  /// Safe to call at any time; it does nothing unless a session is loaded.
  /// Triggered once after the first frame and again on every resume.
  Future<void> revalidate() async {
    if (state.value == null) return;
    try {
      final session = await ref.read(authRepositoryProvider).currentUser();
      if (!ref.mounted) return;
      state = AsyncData(session);
    } on UnauthorizedFailure {
      await sessionExpired();
    } on Failure {
      // Offline: keep the stored identity. Only an explicit 401/403 above
      // signs the user out; the next resume or pull-to-refresh tries again.
    }
  }

  /// Called by the network layer on `401` and when a restored session fails
  /// validation. Clears every store through [SessionReset], then signs out.
  Future<void> sessionExpired() async {
    if (state.value == null) return;
    await ref.read(sessionResetProvider).run();
    await Logout(ref.read(authRepositoryProvider))(notifyServer: false);
    await _bindAccount(null);
    if (!ref.mounted) return;
    state = const AsyncData(null);
  }

  Future<void> logout({bool deleteLocalData = false}) async {
    // Ask the middleware to revoke the token before SessionReset removes the
    // credentials that authenticate the call.
    await Logout(ref.read(authRepositoryProvider))();
    await ref.read(sessionResetProvider).run(deleteLocalData: deleteLocalData);
    await _bindAccount(null);
    if (!ref.mounted) return;
    state = const AsyncData(null);
  }
}

final authControllerProvider =
    AsyncNotifierProvider<AuthController, AuthSession?>(AuthController.new);

/// The signed-in identity, or `null` while signed out.
///
/// A separate read-only provider so screens such as the profile page can be
/// built and tested without standing up the whole auth repository.
final currentSessionProvider = Provider<AuthSession?>(
  (ref) => ref.watch(authControllerProvider).value,
);
