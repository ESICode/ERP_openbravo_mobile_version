import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/features/notifications/presentation/state/notifications_controller.dart';

void main() {
  late ProviderContainer container;

  NotificationsController controller() =>
      container.read(notificationsControllerProvider.notifier);
  List<AppNotification> notifications() =>
      container.read(notificationsControllerProvider);
  int unread() => container.read(unreadNotificationsCountProvider);

  setUp(() {
    container = ProviderContainer.test();
  });

  test('keeps the newest notification first and counts unread entries', () {
    controller().otpSent(code: '246810');
    controller().otpResent(code: '135790');
    controller().passwordResetSucceeded();

    expect(notifications(), hasLength(3));
    expect(notifications().first.type, AppNotificationType.passwordReset);
    expect(notifications().last.type, AppNotificationType.otp);
    expect(notifications().last.message, contains('246810'));
    expect(notifications().every((notification) => !notification.read), isTrue);
    expect(unread(), 3);
  });

  test('markAllRead clears the unread count', () {
    controller().otpSent(code: '246810');
    controller().passwordResetSucceeded();

    controller().markAllRead();

    expect(unread(), 0);
    expect(notifications().every((notification) => notification.read), isTrue);
  });

  test('clear removes every notification', () {
    controller().otpSent(code: '246810');
    controller().passwordResetSucceeded();

    controller().clear();

    expect(notifications(), isEmpty);
    expect(unread(), 0);
  });

  test('caps the list at maxEntries', () {
    for (
      var index = 0;
      index < NotificationsController.maxEntries + 5;
      index++
    ) {
      controller().otpResent(code: '135790');
    }

    expect(notifications(), hasLength(NotificationsController.maxEntries));
  });
}
