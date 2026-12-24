import 'package:flutter/material.dart';

import '../../../../../core/utils/formatters.dart';
import '../../../documents/models/library_document.dart';
import '../../../kit/kit_buttons.dart';
import '../../../kit/kit_sections.dart';
import '../../../kit/kit_style.dart';
import '../../services/tenant_documents_service.dart';
import '../tenant_atoms.dart';
import '../tenant_icons.dart';

LibraryDocument? tenantIdentityOf(List<LibraryDocument> documents) {
  LibraryDocument? best;
  for (final document in documents) {
    if (!TenantDocumentsService.isIdentity(document)) continue;
    if (best == null || document.createdAt.isAfter(best.createdAt)) {
      best = document;
    }
  }
  return best;
}

class const TenantDocumentsTab({
  super.key,
  required final List<LibraryDocument>? documents,
  required final bool canWrite,
  required final VoidCallback onReplaceIdentity,
  required final VoidCallback onAdd,
  required final void Function(LibraryDocument document) onView,
  required final void Function(LibraryDocument document) onDownload,
  required final void Function(LibraryDocument document) onArchive,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final all = documents;
    if (all == null) {
      return const KitEmpty(
        title: 'Documents indisponibles',
        message: 'La bibliothèque de documents n’est pas accessible avec votre rôle ou votre formule.',
        icon: TenantIcons.documents,
      );
    }
    final identity = tenantIdentityOf(all);
    final others = [
      for (final document in all)
        if (!TenantDocumentsService.isIdentity(document)) document,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const KitSection(title: 'Pièce d’identité'),
        const SizedBox(height: 10),
        KitCard(
          framed: true,
          gap: 8,
          children: [
            Row(
              spacing: 10,
              children: [
                const Icon(
                  TenantIcons.idCard,
                  size: 22,
                  color: KitColors.okDark,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Pièce d’identité', style: _strong),
                      Text(
                        identity == null
                            ? 'Aucun document'
                            : 'Document disponible',
                        style: KitText.tiny.copyWith(
                          color: identity == null
                              ? KitColors.muted
                              : KitColors.okDark,
                        ),
                      ),
                    ],
                  ),
                ),
                if (identity != null) ...[
                  KitIconButton(
                    icon: TenantIcons.view,
                    tooltip: 'Voir la pièce d’identité',
                    color: KitColors.text2,
                    size: 16,
                    onPressed: () => onView(identity),
                  ),
                  KitIconButton(
                    icon: TenantIcons.download,
                    tooltip: 'Télécharger la pièce d’identité',
                    color: KitColors.text2,
                    size: 16,
                    onPressed: () => onDownload(identity),
                  ),
                ],
              ],
            ),
            if (canWrite)
              KitButton(
                label: identity == null
                    ? 'Ajouter la pièce'
                    : 'Remplacer la pièce',
                expanded: true,
                onPressed: onReplaceIdentity,
              ),
          ],
        ),
        if (canWrite)
          TenantSectionHeader(
            title: 'Documents',
            trailing: KitTextButton(
              label: 'Ajouter',
              icon: KitIcons.plus,
              small: true,
              onPressed: onAdd,
            ),
          )
        else
          const KitSection(title: 'Documents'),
        const SizedBox(height: 10),
        if (others.isEmpty)
          const KitEmpty(
            title: 'Aucun document ajouté',
            icon: TenantIcons.documents,
          )
        else
          KitRegister(
            children: [
              for (var i = 0; i < others.length; i++)
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: i == others.length - 1
                        ? null
                        : const Border(
                            bottom: BorderSide(color: KitColors.line),
                          ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
                    child: Row(
                      spacing: 8,
                      children: [
                        const Icon(
                          TenantIcons.pdf,
                          size: 20,
                          color: KitColors.okDark,
                        ),
                        Expanded(
                          child: InkWell(
                            onTap: () => onView(others[i]),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    others[i].file.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: _strong.copyWith(
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  Text(
                                    '${others[i].kind.label} · ${Formatters.fileSize(others[i].file.sizeBytes)}',
                                    style: KitText.tiny,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        KitIconButton(
                          icon: TenantIcons.download,
                          tooltip: 'Télécharger ${others[i].file.name}',
                          color: KitColors.text2,
                          size: 16,
                          onPressed: () => onDownload(others[i]),
                        ),
                        if (canWrite)
                          KitIconButton(
                            icon: TenantIcons.archive,
                            tooltip: 'Archiver ${others[i].file.name}',
                            color: KitColors.error,
                            size: 16,
                            onPressed: () => onArchive(others[i]),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

const _strong = TextStyle(
  fontSize: 13,
  height: 18 / 13,
  fontWeight: FontWeight.w600,
  color: KitColors.text,
);
