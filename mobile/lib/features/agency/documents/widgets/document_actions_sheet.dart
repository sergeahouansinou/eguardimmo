import 'package:flutter/material.dart';

import '../../org_ui/ag_file_icons.dart';
import '../../org_ui/ag_overlays.dart';
import '../../org_ui/ag_style.dart';
import '../models/library_document.dart';

enum DocumentAction() {
  open,
  download,
  archive,
  restore,
}

/// Feuille d'actions d'une pièce. L'archivage n'est proposé qu'avec le droit
/// d'écriture ; le téléchargement reste visible pour un fichier non analysé
/// et en dit la raison.
Future<DocumentAction?> showDocumentActions(
  BuildContext context, {
  required LibraryDocument document,
  required bool canWrite,
}) {
  final readable = document.file.scanStatus.readable;
  return showAgSheet<DocumentAction>(
    context,
    builder: (sheet) => SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 6),
            child: Semantics(
              header: true,
              child: Text(
                document.file.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 17,
                  height: 24 / 17,
                  fontWeight: FontWeight.w600,
                  color: AgC.text,
                ),
              ),
            ),
          ),
          AgSheetOption(
            label: 'Ouvrir',
            icon: AgIcons.eye,
            onTap: () => Navigator.of(sheet).pop(DocumentAction.open),
          ),
          AgSheetOption(
            label: readable ? 'Télécharger' : 'Téléchargement indisponible',
            icon: AgFileIcons.download,
            onTap: () => Navigator.of(sheet).pop(DocumentAction.download),
          ),
          if (canWrite)
            AgSheetOption(
              label: document.archived ? 'Restaurer' : 'Archiver',
              icon: document.archived ? AgIcons.undo : AgFileIcons.archive,
              onTap: () => Navigator.of(sheet).pop(
                document.archived
                    ? DocumentAction.restore
                    : DocumentAction.archive,
              ),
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
}
