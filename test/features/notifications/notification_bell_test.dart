import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/core/l10n/app_strings.dart';
import 'package:hr_app/features/notifications/presentation/state/notifications_controller.dart';
import 'package:hr_app/features/notifications/presentation/widgets/notification_bell.dart';

void main() {
  testWidgets('bell shows the unread count and opens the list', (tester) async {
    final container = ProviderContainer.test();
    container
        .read(notificationsControllerProvider.notifier)
        .otpSent(code: '246810');

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: Scaffold(appBar: _BellAppBar())),
      ),
    );

    expect(find.text('1'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.notifications_none_rounded));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.notifications), findsOneWidget);
    expect(find.text(AppStrings.otpNotificationTitle), findsOneWidget);
    expect(
      find.text(AppStrings.otpNotificationMessage('246810')),
      findsOneWidget,
    );
    expect(container.read(unreadNotificationsCountProvider), 0);

    // The list was opened, so the badge is gone.
    expect(find.text('1'), findsNothing);
  });
}

class _BellAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _BellAppBar();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(actions: const [NotificationBell()]);
  }
}
