import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_strings.dart';

/// The kind of in-app notification, used to pick the list icon.
enum AppNotificationType { otp, passwordReset }

/// One record in the in-app notification list.
///
/// This is deliberately local-only: entries are never sent to or fetched from
/// the ERP. Nothing is added until a server-backed event source exists.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.createdAt,
    this.read = false,
  });

  final String id;
  final AppNotificationType type;
  final String title;
  final String message;
  final DateTime createdAt;
  final bool read;

  AppNotification copyWith({bool? read}) {
    return AppNotification(
      id: id,
      type: type,
      title: title,
      message: message,
      createdAt: createdAt,
      read: read ?? this.read,
    );
  }
}

/// Number shown on the dashboard bell. Zero hides the badge.
final unreadNotificationsCountProvider = Provider<int>((ref) {
  final notifications = ref.watch(notificationsControllerProvider);
  return notifications.where((notification) => !notification.read).length;
});

final notificationsControllerProvider =
    NotifierProvider<NotificationsController, List<AppNotification>>(
      NotificationsController.new,
    );

/// Keeps the newest-first in-app notification list.
///
/// Entries live in memory only, so they disappear when the app process ends.
/// They are also cleared on sign-out to avoid leaking one account's reset
/// details to the next user of the device.
class NotificationsController extends Notifier<List<AppNotification>> {
  static const int maxEntries = 20;

  int _sequence = 0;

  @override
  List<AppNotification> build() => const [];

  void _add({
    required AppNotificationType type,
    required String title,
    required String message,
  }) {
    final now = DateTime.now();
    final notification = AppNotification(
      id: '${now.microsecondsSinceEpoch}_${_sequence++}',
      type: type,
      title: title,
      message: message,
      createdAt: now,
    );
    state = [notification, ...state].take(maxEntries).toList(growable: false);
  }

  void otpSent({required String code}) {
    _add(
      type: AppNotificationType.otp,
      title: AppStrings.otpNotificationTitle,
      message: AppStrings.otpNotificationMessage(code),
    );
  }

  void otpResent({required String code}) {
    _add(
      type: AppNotificationType.otp,
      title: AppStrings.otpResentNotificationTitle,
      message: AppStrings.otpResentNotificationMessage(code),
    );
  }

  void passwordResetSucceeded() {
    _add(
      type: AppNotificationType.passwordReset,
      title: AppStrings.resetNotificationTitle,
      message: AppStrings.resetNotificationMessage,
    );
  }

  void markAllRead() {
    if (state.every((notification) => notification.read)) return;
    state = [
      for (final notification in state) notification.copyWith(read: true),
    ];
  }

  void clear() {
    _sequence = 0;
    state = const [];
  }
}
