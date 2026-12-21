import 'package:flutter/material.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/widgets/register_row.dart';
import '../../../core/widgets/status_pill.dart';
import '../models/app_notification.dart';

class const NotificationTile({
  super.key,
  required final AppNotification notification,
  required final DateTime now,
  required final VoidCallback onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final unread = notification.unread;
    return RegisterRow(
      title: notification.title,
      subtitle: notification.detail,
      status: unread
          ? StatusPill(label: 'Non lue', tone: tone(notification.tone))
          : null,
      note: Formatters.shortDateTime(notification.createdAt, now: now),
      icon: icon(notification.tone),
      iconTone: tone(notification.tone),
      onTap: onOpen,
      semanticLabel: unread
          ? 'Non lue, ${notification.title}'
          : notification.title,
    );
  }

  static PillTone tone(NotificationTone tone) => switch (tone) {
    NotificationTone.info => PillTone.info,
    NotificationTone.success => PillTone.success,
    NotificationTone.warning => PillTone.warning,
    NotificationTone.danger => PillTone.danger,
  };

  static IconData icon(NotificationTone tone) => switch (tone) {
    NotificationTone.info => Icons.notifications_none_rounded,
    NotificationTone.success => Icons.check_circle_outline_rounded,
    NotificationTone.warning => Icons.warning_amber_rounded,
    NotificationTone.danger => Icons.error_outline_rounded,
  };
}
