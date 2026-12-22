import 'package:flutter/material.dart';

import '../../../core/widgets/planche/planche.dart';
import '../models/thread.dart';

enum ConversationAction() {
  open,
  toggleRead,
  toggleArchive,
}

/// Feuille d'actions d'une conversation : le titre est le nom de la
/// contrepartie.
Future<ConversationAction?> showConversationActions(
  BuildContext context, {
  required ThreadSummary thread,
  required String name,
  required bool canMarkRead,
}) => showPlancheSheet<ConversationAction>(
  context,
  title: name,
  builder: (sheet) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PlancheSheetOption(
        label: 'Ouvrir la conversation',
        icon: PlancheIcons.of(0xf8bc),
        onTap: () => Navigator.of(sheet).pop(ConversationAction.open),
      ),
      if (canMarkRead)
        PlancheSheetOption(
          label: thread.unread ? 'Marquer comme lu' : 'Marquer comme non lu',
          icon: PlancheIcons.envelope,
          onTap: () => Navigator.of(sheet).pop(ConversationAction.toggleRead),
        ),
      if (canMarkRead)
        PlancheSheetOption(
          label: thread.archived ? 'Désarchiver' : 'Archiver',
          icon: PlancheIcons.of(0xf871),
          onTap: () =>
              Navigator.of(sheet).pop(ConversationAction.toggleArchive),
        ),
      PlancheSheetOption(
        label: 'Fermer',
        icon: PlancheIcons.xmark,
        tone: PlancheTone.neutral,
        onTap: () => Navigator.of(sheet).pop(),
      ),
    ],
  ),
);
