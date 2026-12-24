import 'package:flutter/material.dart';

import '../../../core/utils/formatters.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_controls.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/document_entry.dart';

extension DocumentCategoryPresentation on DocumentCategory {
  IconData get icon => switch (this) {
    DocumentCategory.lease => SpIcons.receipt,
    DocumentCategory.receipt => SpIcons.receiptFill,
    DocumentCategory.inspection => SpIcons.open,
    DocumentCategory.insurance => SpIcons.hint,
  };

  StatusTone get tone => switch (this) {
    DocumentCategory.lease => StatusTone.info,
    DocumentCategory.receipt => StatusTone.info,
    DocumentCategory.inspection => StatusTone.warn,
    DocumentCategory.insurance => StatusTone.neutral,
  };

  String get section => switch (this) {
    DocumentCategory.lease => 'Bail et pièces partagées',
    _ => label,
  };
}

/// Ligne de document : titre et détail sur une ligne, bouton de
/// téléchargement, et au toucher le détail (catégorie, format, taille, date).
class const DocumentEntryRow({
  super.key,
  required final DocumentEntry entry,
  required final bool open,
  required final bool busy,
  required final VoidCallback onToggle,
  required final void Function(Rect? origin)? onDownload,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final e = entry;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(right: 4),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  button: true,
                  expanded: open,
                  label: '${e.name}, ${e.detail}',
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: onToggle,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 0, 12),
                      child: Row(
                        spacing: 10,
                        children: [
                          SpIco(icon: e.category.icon, tone: e.category.tone),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  e.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: SpText.row.copyWith(
                                    height: 18 / 13,
                                    color: HomeColors.text,
                                  ),
                                ),
                                Text(
                                  e.detail,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: SpText.tiny,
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
              if (busy)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else
                Builder(
                  builder: (context) => SpIconButton(
                    icon: SpIcons.download,
                    label: 'Télécharger ${e.name}',
                    color: SpColors.okDark,
                    onPressed: e.available && onDownload != null
                        ? () => onDownload!(_origin(context))
                        : null,
                  ),
                ),
            ],
          ),
        ),
        if (open)
          Padding(
            padding: const EdgeInsets.fromLTRB(52, 0, 14, 10),
            child: KvTable(
              rows: [
                KvEntry('Catégorie', e.category.section),
                KvEntry('Format', e.format),
                KvEntry('Taille', e.size),
                KvEntry(e.dateLabel, Formatters.dateLong(e.date)),
              ],
            ),
          ),
      ],
    );
  }

  static Rect? _origin(BuildContext context) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }
}
