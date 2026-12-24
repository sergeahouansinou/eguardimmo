import 'package:flutter/material.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/widgets/planche/planche.dart';
import '../models/app_notification.dart';
import 'notification_icons.dart';

/// Ligne `.nt` : pastille ronde de 40 px teintée, titre (w600, w500 une fois
/// lue), heure, détail sur deux lignes et point « Non lue ».
class const NotificationRow({
  super.key,
  required final AppNotification notification,
  required final DateTime now,
  required final VoidCallback onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final unread = notification.unread;
    final detail = notification.detail;
    return PlancheTappable(
      onTap: onOpen,
      minWidth: 0,
      minHeight: 0,
      fill: true,
      focusRadius: 0,
      semanticLabel: unread ? 'Non lue, ${notification.title}' : null,
      builder: (context, pressed) => DecoratedBox(
        decoration: BoxDecoration(
          color: pressed ? PlancheColors.pressed : Colors.transparent,
          border: const Border(bottom: BorderSide(color: PlancheColors.line)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              NotificationBadge(
                type: notification.type,
                tone: notification.tone,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      spacing: 6,
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: PlancheText.t1.copyWith(
                              fontWeight: unread
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                        Text(
                          Formatters.shortDateTime(
                            notification.createdAt,
                            now: now,
                          ),
                          style: PlancheText.t3,
                        ),
                      ],
                    ),
                    if (detail != null && detail.isNotEmpty)
                      Text(
                        detail,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 18 / 13,
                          color: PlancheColors.text2,
                        ),
                      ),
                  ],
                ),
              ),
              if (unread)
                Semantics(
                  label: 'Non lue',
                  child: Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(top: 6),
                    decoration: const BoxDecoration(
                      color: PlancheColors.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pastille `.tn` : cercle de 40 px, glyphe de 20 px.
class const NotificationBadge({
  super.key,
  required final String type,
  required final NotificationTone tone,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: NotificationIcons.background(tone),
          shape: BoxShape.circle,
        ),
        child: Icon(
          NotificationIcons.of(type, tone),
          size: 20,
          color: NotificationIcons.foreground(tone),
        ),
      ),
    );
  }
}
