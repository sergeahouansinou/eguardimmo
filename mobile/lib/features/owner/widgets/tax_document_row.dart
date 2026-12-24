import 'package:flutter/material.dart';

import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_style.dart';
import 'paper_download_button.dart';
import 'paper_style.dart';

/// « Documents fiscaux » : la pièce à télécharger, en une ligne.
class const TaxDocumentRow({
  super.key,
  required final String title,
  required final String meta,
  required final bool busy,
  required final void Function(Rect? origin)? onDownload,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return RegGroup(
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
            child: Row(
              spacing: 10,
              children: [
                const ExcludeSemantics(
                  child: SizedBox.square(
                    dimension: 24,
                    child: Center(
                      child: Icon(
                        SpIcons.receipt,
                        size: 20,
                        color: SpColors.warnDark,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: PaperText.lineTitle,
                      ),
                      Text(
                        meta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SpText.tiny,
                      ),
                    ],
                  ),
                ),
                PaperDownloadButton(
                  label: 'Télécharger $title',
                  busy: busy,
                  onDownload: onDownload,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
