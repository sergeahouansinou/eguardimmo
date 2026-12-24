import 'package:flutter/material.dart';

import '../../../../core/state/idempotent_writes.dart';
import '../../shared/planche/planche.dart';
import 'planning_dialogs.dart';

/// Demande confirmation, lance l'écriture, puis annonce le résultat : un
/// toast de succès, ou le message du serveur en rouge.
Future<bool> confirmAndRun(
  BuildContext context, {
  required Future<WriteResult> Function() action,
  required String message,
  required String confirmLabel,
  required IconData icon,
  required String done,
  bool destructive = false,
}) async {
  final confirmed = await confirmPlanning(
    context,
    message: message,
    confirmLabel: confirmLabel,
    icon: icon,
    destructive: destructive,
  );
  if (!confirmed || !context.mounted) return false;
  final result = await action();
  if (!context.mounted) return false;
  switch (result) {
    case WriteDone():
      showPlancheToast(context, done);
      return true;
    case WriteRefused(:final message):
      showPlancheToast(context, message, error: true);
    case WriteIgnored():
      break;
  }
  return false;
}

/// État « la fiche n'existe plus » (supprimée ici ou ailleurs).
class const GoneView({
  super.key,
  required final String title,
  required final String message,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheScroll(
      children: [
        PlancheEmpty(
          title: title,
          message: message,
          icon: PlancheIcons.trash,
          action: PlancheOutlineButton(
            label: 'Retour au planning',
            expanded: false,
            onPressed: () => Navigator.of(context).maybePop<Object?>(),
          ),
        ),
      ],
    );
  }
}
