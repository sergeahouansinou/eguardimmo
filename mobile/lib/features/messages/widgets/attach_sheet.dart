import 'package:flutter/material.dart';

import '../../../core/widgets/planche/planche.dart';
import '../models/attachment_rules.dart';

enum AttachChoice() {
  camera,
  gallery,
  document,
}

/// Feuille « Joindre » : appareil photo, photothèque ou document PDF.
Future<AttachChoice?> showAttachSheet(
  BuildContext context,
) => showPlancheSheet<AttachChoice>(
  context,
  title: 'Joindre',
  builder: (sheet) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PlancheSheetOption(
        label: 'Prendre une photo',
        icon: PlancheIcons.camera,
        onTap: () => Navigator.of(sheet).pop(AttachChoice.camera),
      ),
      PlancheSheetOption(
        label: 'Photos et captures d’écran',
        icon: PlancheIcons.of(0xf76a),
        onTap: () => Navigator.of(sheet).pop(AttachChoice.gallery),
      ),
      PlancheSheetOption(
        label: 'Document PDF',
        icon: PlancheIcons.of(0xf62d),
        onTap: () => Navigator.of(sheet).pop(AttachChoice.document),
      ),
      PlancheSheetOption(
        label: 'Fermer',
        icon: PlancheIcons.xmark,
        tone: PlancheTone.neutral,
        onTap: () => Navigator.of(sheet).pop(),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        child: Text(
          '${AttachmentRules.maxFiles} fichiers au plus par message, 10 Mo chacun.',
          style: PlancheText.t2,
        ),
      ),
    ],
  ),
);
