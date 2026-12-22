import 'package:flutter/material.dart';

import '../../../core/utils/formatters.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/owner_document.dart';
import 'owner_icons.dart';
import 'paper_download_button.dart';
import 'paper_style.dart';

/// Onglet « Documents » : les pièces du mandat qui couvre le bien.
class const PropertyDocuments({
  super.key,
  required final List<OwnerDocument> documents,
  required final bool Function(String id) isBusy,
  required final void Function(OwnerDocument document, Rect? origin) onDownload,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (documents.isEmpty) {
      return const NoteLine(
        icon: OwnerIcons.note,
        text: 'Aucun document n’est partagé pour ce mandat.',
      );
    }
    return RegGroup(
      children: [
        for (final document in documents)
          _DocumentLine(
            document: document,
            busy: isBusy(document.id),
            onDownload: (origin) => onDownload(document, origin),
          ),
      ],
    );
  }
}

class const _DocumentLine({
  required final OwnerDocument document,
  required final bool busy,
  required final void Function(Rect? origin) onDownload,
}) extends StatelessWidget {
  String get _meta => [
    document.kindLabel,
    ?document.fileType,
    if (document.sizeBytes case final size?) Formatters.fileSize(size),
    if (document.sharedAt case final shared?)
      Formatters.dateLong(shared.toLocal()),
  ].join(' · ');

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
      child: Row(
        spacing: 10,
        children: [
          const ExcludeSemantics(
            child: SizedBox.square(
              dimension: 24,
              child: Center(
                child: Icon(
                  OwnerIcons.document,
                  size: 20,
                  color: HomeColors.accentDark,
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
                Text(
                  _meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SpText.tiny,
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
