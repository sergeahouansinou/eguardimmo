import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../kit/kit_fields.dart';
import '../../kit/kit_overlays.dart';
import '../../kit/kit_style.dart';
import '../models/mandate_documents.dart';
import '../viewmodels/mandate_files_viewmodel.dart';

typedef ChosenFile = ({String id, String name});

/// Choix de la pièce signée : dépôt d'un nouveau fichier (PDF ou image,
/// 10 Mo) ou pièce déjà déposée pour ce mandat. Renvoie null si rien n'est
/// choisi ; un refus de dépôt reste affiché dans la feuille.
Future<ChosenFile?> showFileChoice(
  BuildContext context, {
  required MandateFilesViewModel files,
}) => showKitSheet<ChosenFile>(
  context,
  builder: (sheetContext) => ListenableBuilder(
    listenable: files,
    builder: (context, _) {
      final library = files.state.dataOrNull ?? const <LibraryFile>[];
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const KitSheetTitle('Pièce signée'),
          KitSheetOption(
            label: files.uploading
                ? 'Dépôt en cours…'
                : 'Choisir un fichier (PDF, JPEG, PNG, WebP · 10 Mo)',
            icon: KitIcons.plus,
            onTap: files.uploading
                ? null
                : () async {
                    final uploaded = await files.pickAndUpload();
                    if (uploaded != null && sheetContext.mounted) {
                      Navigator.of(sheetContext)
                          .pop((id: uploaded.id, name: uploaded.name));
                    }
                  },
          ),
          if (files.uploadError case final message?)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(message, style: KitText.error),
            ),
          if (library.any((file) => file.readable)) ...[
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text(
                'Ou une pièce déjà déposée pour ce mandat',
                style: KitText.sub,
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    for (final file in library)
                      if (file.readable)
                        KitSheetOption(
                          label: file.name,
                          detail: Formatters.fileSize(file.sizeBytes),
                          onTap: () =>
                              Navigator.of(sheetContext)
                                  .pop((id: file.fileId, name: file.name)),
                        ),
                  ],
                ),
              ),
            ),
          ],
        ],
      );
    },
  ),
);

/// Ligne de groupe de champs qui ouvre le choix d'une pièce.
class const FileChoiceField({
  super.key,
  required final ChosenFile? chosen,
  required final VoidCallback onTap,
  required final String placeholder,
  required final String label,
  final bool invalid = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => KitPickField(
    value: chosen?.name,
    placeholder: placeholder,
    invalid: invalid,
    trailing: KitIcons.file,
    semanticLabel: label,
    onTap: onTap,
  );
}
