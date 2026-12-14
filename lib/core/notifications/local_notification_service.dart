import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../l10n/app_strings.dart';
import '../logging/app_log.dart';
import 'download_notification_payload.dart';

/// Called when the user taps a notification that carries a payload.
typedef NotificationTapCallback = void Function(String? payload);

/// Posts local events to the Android notification shade.
///
/// Used for the password-reset security events and for attachment download
/// progress. These are local notifications: the app triggers them directly, so
/// no Firebase or other push provider is involved. They are Android-only
/// because that is the only platform this app currently ships for.
class LocalNotificationService {
  LocalNotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String _channelId = 'hr_security';
  static const String _channelName = 'Keamanan Akun';
  static const String _channelDescription =
      'Notifikasi kode OTP dan perubahan kata sandi';
  static const String _downloadChannelId = 'hr_downloads';
  static const String _downloadChannelName = 'Unduhan File';
  static const String _downloadChannelDescription =
      'Progres unduhan lampiran pengajuan';
  static const String _icon = 'ic_stat_hr';
  static const int _otpNotificationId = 1001;
  static const int _resetNotificationId = 1002;
  static const int _downloadNotificationId = 2001;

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
  NotificationTapCallback? _onTap;

  /// Registers the tap handler and prepares the channels.
  ///
  /// Must run before the first notification is shown so a tap on a
  /// already-posted download is routed. Safe to call more than once.
  Future<void> initialize({NotificationTapCallback? onTap}) async {
    if (onTap != null) _onTap = onTap;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    await _ensureInitialized();
    await _requestPermissionOnce();
  }

  /// Payload of the notification that cold-started the app, if any.
  ///
  /// Read once at startup; returns `null` when the app was launched normally
  /// or the launch response has no payload.
  Future<String?> launchPayload() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    try {
      final details = await _plugin.getNotificationAppLaunchDetails();
      if (details == null || !details.didNotificationLaunchApp) return null;
      return details.notificationResponse?.payload;
    } on Object catch (error) {
      AppLog.of('notifications').warning('launch details failed', error);
      return null;
    }
  }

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

  /// First entry of a server download, shown while the size is still unknown.
  Future<void> showDownloadStarted(String fileName) => _show(
    id: _downloadNotificationId,
    title: AppStrings.downloadNotificationTitle,
    body: AppStrings.downloadNotificationStarted(fileName),
    details: _downloadDetails(
      ongoing: true,
      showProgress: true,
      indeterminate: true,
    ),
  );

  /// Replaces the indeterminate entry with a percentage bar.
  ///
  /// Dio reports `total <= 0` when the server omits `Content-Length`; keep the
  /// indeterminate bar in that case instead of inventing a percentage.
  Future<void> showDownloadProgress(
    String fileName, {
    required int received,
    required int total,
  }) {
    if (total <= 0) return showDownloadStarted(fileName);
    final percent = ((received / total) * 100).clamp(0, 100).round();
    return _show(
      id: _downloadNotificationId,
      title: AppStrings.downloadNotificationTitle,
      body: AppStrings.downloadNotificationProgress(fileName, percent),
      details: _downloadDetails(
        ongoing: true,
        showProgress: true,
        progress: percent,
      ),
    );
  }

  Future<void> showDownloadComplete(
    String fileName, {
    String? location,
    String? extension,
  }) {
    final (name, ext) = _split(fileName);
    return _show(
      id: _downloadNotificationId,
      title: AppStrings.downloadNotificationCompleteTitle,
      body: AppStrings.downloadNotificationComplete(fileName),
      details: _downloadDetails(),
      payload: DownloadNotificationPayload(
        location: location,
        name: name,
        extension: extension ?? ext,
      ).encode(),
    );
  }

  Future<void> showDownloadFailed(String fileName) => _show(
    id: _downloadNotificationId,
    title: AppStrings.downloadNotificationFailedTitle,
    body: AppStrings.downloadNotificationFailed(fileName),
    details: _downloadDetails(),
    // A failed download has nothing to open, but the tap can still take the
    // user to the Downloads page.
    payload: const DownloadNotificationPayload().encode(),
  );

  static (String, String) _split(String fileName) {
    final dot = fileName.lastIndexOf('.');
    if (dot > 0 && dot < fileName.length - 1) {
      return (fileName.substring(0, dot), fileName.substring(dot + 1));
    }
    return (fileName, '');
  }

  static NotificationDetails _downloadDetails({
    bool ongoing = false,
    bool showProgress = false,
    bool indeterminate = false,
    int progress = 0,
  }) => NotificationDetails(
    android: AndroidNotificationDetails(
      _downloadChannelId,
      _downloadChannelName,
      channelDescription: _downloadChannelDescription,
      // A low-importance channel shows the row in the shade without a sound
      // or heads-up banner interrupting whatever the user is doing.
      importance: Importance.low,
      priority: Priority.low,
      icon: _icon,
      category: AndroidNotificationCategory.progress,
      playSound: false,
      enableVibration: false,
      showWhen: false,
      onlyAlertOnce: true,
      ongoing: ongoing,
      autoCancel: !ongoing,
      showProgress: showProgress,
      maxProgress: 100,
      progress: progress,
      indeterminate: indeterminate,
    ),
  );

  Future<void> _show({
    required int id,
    required String title,
    required String body,
    NotificationDetails details = _details,
    String? payload,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;

    try {
      await _ensureInitialized();
      await _requestPermissionOnce();
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: details,
        payload: payload,
      );
    } on Object catch (error) {
      // A failed notification must never break the flow that triggered it;
      // the in-app SnackBar, bell and dialog remain available.
      AppLog.of('notifications').warning('show failed', error);
    }
  }

  Future<void> _ensureInitialized() async {
    if (_initialized) return;

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings(_icon),
      ),
      onDidReceiveNotificationResponse: (response) =>
          _onTap?.call(response.payload),
    );

    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: _channelDescription,
        importance: Importance.high,
      ),
    );
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _downloadChannelId,
        _downloadChannelName,
        description: _downloadChannelDescription,
        importance: Importance.low,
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
