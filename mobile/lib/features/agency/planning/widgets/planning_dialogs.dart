import 'package:flutter/material.dart';

import '../../shared/planche/planche.dart';

/// Confirmation « Confirmation » de la maquette (`.dlg` à actions texte) :
/// l'icône et la teinte du titre disent la nature de l'action.
Future<bool> confirmPlanning(
  BuildContext context, {
  required String message,
  required String confirmLabel,
  required IconData icon,
  bool destructive = false,
}) async {
  final confirmed = await showPlancheDialog<bool>(
    context,
    builder: (dialogContext) => PlancheDialog(
      title: 'Confirmation',
      message: message,
      icon: icon,
      tone: destructive ? PlancheTone.danger : PlancheTone.ok,
      textActions: true,
      actions: [
        PlancheTextButton(
          label: 'Annuler',
          neutral: true,
          onPressed: () => Navigator.of(dialogContext).pop(false),
        ),
        PlancheTextButton(
          label: confirmLabel,
          danger: destructive,
          onPressed: () => Navigator.of(dialogContext).pop(true),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
