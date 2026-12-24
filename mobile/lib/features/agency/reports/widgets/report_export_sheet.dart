import 'package:flutter/material.dart';

import '../../org_ui/ag_overlays.dart';
import '../../org_ui/ag_style.dart';
import '../models/report_exports.dart';

class const ExportChoice({
  required final String label,
  required final IconData icon,
  required final Future<ExportOutcome> Function() run,
}) {}

/// Feuille « Exporter » : un choix lance l'export demandé au serveur, puis un
/// bandeau annonce le fichier remis ou la raison du refus.
Future<void> showReportExportSheet(
  BuildContext context, {
  required String title,
  required List<ExportChoice> choices,
}) async {
  final choice = await showAgSheet<ExportChoice>(
    context,
    builder: (sheet) => SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AgSheetTitle(title: title),
          for (final option in choices)
            AgSheetOption(
              label: option.label,
              icon: option.icon,
              onTap: () => Navigator.of(sheet).pop(option),
            ),
          AgSheetOption(
            label: 'Fermer',
            icon: AgIcons.close,
            onTap: () => Navigator.of(sheet).pop(),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (choice == null || !context.mounted) return;
  final outcome = await choice.run();
  if (!context.mounted) return;
  agToast(
    context,
    outcome.failure ?? 'Export prêt : ${choice.label}',
    warning: !outcome.done,
  );
}
