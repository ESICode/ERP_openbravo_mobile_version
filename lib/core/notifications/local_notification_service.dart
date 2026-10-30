import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../l10n/app_strings.dart';

/// Posts the password-reset security events to the Android notification shade.
///
/// These are local notifications: the app triggers them directly, so no
/// Firebase or other push provider is involved. They are Android-only because
/// that is the only platform this app currently ships for.
class LocalNotificationService {
  LocalNotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String _channelId = 'hr_security';
  static const String _channelName = 'Keamanan Akun';
  static const String _channelDescription =
      'Notifikasi kode OTP dan perubahan kata sandi';
  static const String _icon = 'ic_stat_hr';
  static const int _otpNotificationId = 1001;
  static const int _resetNotificationId = 1002;

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      icon: _icon,
      category: AndroidNotificationCategory.message,
    ),
  );

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;
  bool _permissionRequested = false;

  Future<void> showOtp(String code) => _show(
    id: _otpNotificationId,
    title: AppStrings.otpNotificationTitle,
    body: AppStrings.otpNotificationMessage(code),
  );

  Future<void> showOtpResent(String code) => _show(
    id: _otpNotificationId,
    title: AppStrings.otpResentNotificationTitle,
    body: AppStrings.otpResentNotificationMessage(code),
  );

  Future<void> showPasswordResetSuccess() => _show(
    id: _resetNotificationId,
    title: AppStrings.resetNotificationTitle,
    body: AppStrings.resetNotificationMessage,
  );

  Future<void> _show({
    required int id,
    required String title,
    required String body,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;

    try {
      await _ensureInitialized();
      await _requestPermissionOnce();
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: _details,
      );
    } on Object catch (error) {
      // A failed notification must never break the reset flow; the in-app
      // SnackBar, bell and dialog remain available.
      debugPrint('local notifications: $error');
    }
  }

  Future<void> _ensureInitialized() async {
    if (_initialized) return;

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings(_icon),
      ),
    );

    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            _channelId,
            _channelName,
            description: _channelDescription,
            importance: Importance.high,
          ),
        );

    _initialized = true;
  }

  /// Android 13+ shows a permission prompt; older versions return without one.
  /// Asking once per process is enough because Android remembers the answer.
  Future<void> _requestPermissionOnce() async {
    if (_permissionRequested) return;
    _permissionRequested = true;

    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
  }
}
