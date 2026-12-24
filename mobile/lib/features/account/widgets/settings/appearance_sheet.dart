import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';
import '../../models/appearance_mode.dart';

/// Feuille « Apparence » de la maquette 42 : trois choix et « Fermer ».
Future<AppearanceMode?> showAppearanceSheet(
  BuildContext context, {
  required AppearanceMode current,
}) => showPlancheSheet<AppearanceMode>(
  context,
  title: 'Apparence',
  builder: (sheet) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final mode in AppearanceMode.values)
        PlancheSheetOption(
          label: mode.label,
          icon: mode.icon,
          selected: mode == current,
          onTap: () => Navigator.of(sheet).pop(mode),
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
