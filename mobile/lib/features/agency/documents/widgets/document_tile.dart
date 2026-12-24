import 'package:flutter/material.dart';

import '../../org_ui/ag_badge.dart';
import '../../org_ui/ag_buttons.dart';
import '../../org_ui/ag_file_icons.dart';
import '../../org_ui/ag_icon_tile.dart';
import '../../org_ui/ag_style.dart';
import '../models/document_presentation.dart';
import '../models/documents_overview.dart';
import '../models/library_document.dart';

/// Une pièce de la bibliothèque (`.tc`) : pastille de nature, nom, rattachement,
/// poids, date et statut ; le bouton de droite ouvre les actions.
class const DocumentTile({
  super.key,
  required final LibraryDocument document,
  required final VoidCallback onOpen,
  required final VoidCallback onMore,
  final DocumentsOverview? overview,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final style = kindStyle(document.kind);
    final badge = documentBadge(document);
    final name = document.file.name;
    return Padding(
      padding: const EdgeInsets.only(left: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: [
                name,
                documentSubject(document.subject, overview),
                documentMeta(document),
                ?badge?.label,
              ].join(', '),
              excludeSemantics: true,
              child: InkWell(
                onTap: onOpen,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 12,
                    children: [
                      AgIconTile(icon: style.icon, tone: style.tone),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AgText.title.copyWith(fontSize: 13),
                            ),
                            Text(
                              documentSubject(document.subject, overview),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AgText.caption,
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 2,
                              children: [
                                Text(
                                  documentMeta(document),
                                  style: AgText.tiny,
                                ),
                                if (badge != null)
                                  AgBadge(label: badge.label, tone: badge.tone),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4, right: 2),
            child: AgIconButton(
              icon: AgFileIcons.kebab,
              label: 'Actions pour $name',
              onPressed: onMore,
            ),
          ),
        ],
      ),
    );
  }
}
