import 'package:flutter/material.dart';

import '../../../core/utils/formatters.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/owner_document.dart';
import 'paper_download_button.dart';
import 'paper_style.dart';

Color _badgeColor(DocumentCategory category) => switch (category) {
  DocumentCategory.mandate => SpColors.okDark,
  DocumentCategory.statements ||
  DocumentCategory.insurance => HomeColors.accentDark,
  DocumentCategory.fiscal => SpColors.warnDark,
  DocumentCategory.diagnostics || DocumentCategory.other => HomeColors.muted,
};

Color _iconColor(DocumentCategory category) =>
    category == DocumentCategory.mandate
    ? HomeColors.accentDark
    : _badgeColor(category);

/// Ligne de l'écran 205 : icône, nom, détail, catégorie et téléchargement.
class const DocumentRow({
  super.key,
  required final OwnerDocument document,
  required final bool busy,
  required final void Function(Rect? origin)? onDownload,
}) extends StatelessWidget {
  String get _meta => [
    ?document.fileType,
    if (document.sizeBytes case final size?) Formatters.fileSize(size),
    if (document.sharedAt case final shared?)
      'partagé le ${Formatters.dateLong(shared.toLocal())}',
  ].join(' · ');

  @override
  Widget build(BuildContext context) {
    final category = document.category;
    final meta = _meta;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        spacing: 10,
        children: [
          ExcludeSemantics(
            child: SizedBox.square(
              dimension: 24,
              child: Center(
                child: Icon(
                  SpIcons.receipt,
                  size: 20,
                  color: _iconColor(category),
                ),
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  document.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: PaperText.rowTitle,
                ),
                if (meta.isNotEmpty)
                  Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SpText.tiny,
                  ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 4,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      category.label,
                      style: SpText.support.copyWith(
                        fontWeight: FontWeight.w600,
                        color: _badgeColor(category),
                      ),
                    ),
                    if (!document.byAgency) const _OwnBadge(),
                  ],
                ),
              ],
            ),
          ),
          PaperDownloadButton(
            label: 'Télécharger ${document.title}',
            busy: busy,
            onDownload: onDownload,
          ),
        ],
      ),
    );
  }
}

class const _OwnBadge() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final style = SpText.support.copyWith(fontWeight: FontWeight.w600);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 7,
      children: [
        Text('·', style: style.copyWith(color: SpColors.dot)),
        Flexible(
          child: Text(
            'Ajouté par vous',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
      ],
    );
  }
}
