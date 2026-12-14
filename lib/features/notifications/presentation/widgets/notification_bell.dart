import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_strings.dart';
import '../state/notifications_controller.dart';
import 'notification_sheet.dart';

/// Notification action with a live unread count.
///
/// The dashboard header renders it white on blue via [iconColor] and a
/// translucent circular [fillColor]; the defaults keep the plain icon.
class NotificationBell extends ConsumerWidget {
  const NotificationBell({
    super.key,
    this.iconColor,
    this.fillColor,
    this.iconSize = 24,
  });

  final Color? iconColor;
  final Color? fillColor;
  final double iconSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadNotificationsCountProvider);

    final button = IconButton(
      tooltip: AppStrings.notifications,
      onPressed: () => showNotificationSheet(context, ref),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 40, height: 40),
      icon: Badge.count(
        count: unread,
        isLabelVisible: unread > 0,
        child: Icon(
          Icons.notifications_none_rounded,
          size: iconSize,
          color: iconColor,
        ),
      ),
    );

    if (fillColor == null) return button;

    return DecoratedBox(
      decoration: BoxDecoration(color: fillColor, shape: BoxShape.circle),
      child: button,
    );
  }
}
