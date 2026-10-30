import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_strings.dart';
import '../../features/auth/presentation/pages/forgot_password_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/otp_verification_page.dart';
import '../../features/auth/presentation/pages/profile_page.dart';
import '../../features/auth/presentation/pages/reset_password_page.dart';
import '../../features/auth/presentation/state/auth_controller.dart';
import '../../features/auth/presentation/state/password_reset_controller.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../pages/splash_page.dart';
import 'routes.dart';

bool _isPasswordResetLocation(String location) =>
    location == Routes.forgotPassword ||
    location == Routes.forgotPasswordOtp ||
    location == Routes.forgotPasswordReset;

/// Bridges Riverpod auth state to `GoRouter.refreshListenable`.
class _RouterRefresh extends ChangeNotifier {
  void notify() => notifyListeners();
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh();
  ref.onDispose(refresh.dispose);
  ref.listen(authControllerProvider, (_, _) => refresh.notify());

  return GoRouter(
    // Lets Flutter persist and restore the navigation stack across process
    // death, so the user returns to the page they left.
    restorationScopeId: 'router',
    initialLocation: Routes.splash,
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final location = state.matchedLocation;
      final onLogin = location == Routes.login;
      final onSplash = location == Routes.splash;
      final onPasswordReset = _isPasswordResetLocation(location);

      // Still resolving the restored session.
      if (auth.isLoading && !auth.hasValue) {
        // Stay put on the splash, login or reset flow; only unknown routes
        // bounce.
        return (onSplash || onLogin || onPasswordReset) ? null : Routes.splash;
      }

      final authenticated = auth.value != null;
      if (!authenticated) {
        // The reset flow is public, like login. Its own routes guard the later
        // steps until an OTP has been requested/verified.
        return (onLogin || onPasswordReset) ? null : Routes.login;
      }

      // A signed-in user belongs on the dashboard. This also sends a fresh
      // sign-in straight there: there is no hand-off screen. The reset flow is
      // exempt because Profil Saya opens it on top of the dashboard.
      return (onSplash || onLogin) ? Routes.dashboard : null;
    },
    routes: [
      GoRoute(path: Routes.splash, builder: (_, _) => const SplashPage()),
      GoRoute(path: Routes.login, builder: (_, _) => const LoginPage()),
      GoRoute(
        path: Routes.forgotPassword,
        builder: (_, state) {
          final extra = state.extra;
          final request = extra is PasswordResetRequest
              ? extra
              : const PasswordResetRequest(origin: PasswordResetOrigin.login);
          return ForgotPasswordPage(request: request);
        },
        routes: [
          GoRoute(
            path: Routes.forgotPasswordOtpSegment,
            redirect: (_, _) {
              final stage = ref.read(passwordResetControllerProvider).stage;
              switch (stage) {
                case PasswordResetStage.idle:
                  return Routes.forgotPassword;
                case PasswordResetStage.verified:
                  return Routes.forgotPasswordReset;
                case PasswordResetStage.codeSent:
                  return null;
              }
            },
            builder: (_, _) => const OtpVerificationPage(),
          ),
          GoRoute(
            path: Routes.forgotPasswordResetSegment,
            redirect: (_, _) {
              final stage = ref.read(passwordResetControllerProvider).stage;
              if (stage == PasswordResetStage.verified) return null;
              return stage == PasswordResetStage.codeSent
                  ? Routes.forgotPasswordOtp
                  : Routes.forgotPassword;
            },
            builder: (_, _) => const ResetPasswordPage(),
          ),
        ],
      ),
      GoRoute(
        path: Routes.dashboard,
        builder: (_, _) => const DashboardPage(),
        routes: [
          GoRoute(
            path: Routes.profileSegment,
            builder: (_, _) => const ProfilePage(),
          ),
          GoRoute(
            path: Routes.settingsSegment,
            builder: (_, _) => const SettingsPage(),
          ),
        ],
      ),
      // Restored stacks from earlier builds may still point here.
      GoRoute(
        path: Routes.legacyConnecting,
        redirect: (_, _) => Routes.dashboard,
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text(AppStrings.pageNotFound)),
      body: Center(child: Text(state.uri.toString())),
    ),
  );
});
