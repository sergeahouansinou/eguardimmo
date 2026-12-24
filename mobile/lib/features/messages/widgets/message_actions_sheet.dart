import 'package:flutter/material.dart';

import '../../../core/widgets/planche/planche.dart';

enum MessageAction() {
  copy,
  redact,
}

/// Feuille « Votre message » : copier le texte, ou le retirer tant que le
/// retrait est permis.
Future<MessageAction?> showMessageActions(
  BuildContext context, {
  required bool canRedact,
}) => showPlancheSheet<MessageAction>(
  context,
  title: 'Votre message',
  builder: (sheet) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PlancheSheetOption(
        label: 'Copier le texte',
        icon: PlancheIcons.docOnDoc,
        onTap: () => Navigator.of(sheet).pop(MessageAction.copy),
      ),
      if (canRedact)
        PlancheSheetOption(
          label: 'Retirer le message',
          icon: PlancheIcons.trash,
          tone: PlancheTone.danger,
          onTap: () => Navigator.of(sheet).pop(MessageAction.redact),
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
