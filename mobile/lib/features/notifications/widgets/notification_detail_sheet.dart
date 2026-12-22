import 'package:flutter/material.dart';

import '../../../core/routes/app_location.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/planche/planche.dart';
import '../models/app_notification.dart';
import 'notification_row.dart';

/// Feuille de détail : pastille, titre et date, texte, « Fermer » et, quand
/// le lien est connu de l'application, « Ouvrir ». Renvoie la destination
/// choisie, `null` si la feuille est simplement fermée.
Future<AppLocation?> showNotificationDetail(
  BuildContext context,
  AppNotification notification, {
  required AppLocation? target,
}) => showPlancheSheet<AppLocation>(
  context,
  builder: (sheet) => PlancheSheetPanel(
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            NotificationBadge(type: notification.type, tone: notification.tone),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      notification.title,
                      style: PlancheText.h.copyWith(
                        fontSize: 15,
                        height: 20 / 15,
                      ),
                    ),
                  ),
                  Text(
                    Formatters.dateTime(notification.createdAt.toLocal()),
                    style: PlancheText.t3,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      if (notification.detail case final detail? when detail.isNotEmpty)
        Text(
          detail,
          style: const TextStyle(
            fontSize: 14,
            height: 20 / 14,
            color: PlancheColors.text2,
          ),
        ),
      Row(
        spacing: 8,
        children: [
          Expanded(
            child: PlancheTextButton(
              label: 'Fermer',
              underline: false,
              onPressed: () => Navigator.of(sheet).pop(),
            ),
          ),
          if (target != null)
            Expanded(
              child: PlancheButton(
                label: 'Ouvrir',
                expanded: true,
                onPressed: () => Navigator.of(sheet).pop(target),
              ),
            ),
        ],
      ),
    ],
  ),
);
