import 'package:flutter/material.dart';

import '../../../../../core/documents/pdf_preview.dart';
import '../../../../../core/services/api_client.dart';
import '../../../../../core/services/api_exception.dart';
import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/utils/api_error_text.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/skeleton.dart';
import 'reg/reg_controls.dart';
import 'reg/reg_parts.dart';
import 'reg/reg_style.dart';

class const PdfBlock({
  super.key,
  required final String fileName,
  required final Future<DownloadedFile> Function() load,
  required final VoidCallback onExpand,
}) extends StatefulWidget {
  @override
  State<PdfBlock> createState() => _PdfBlockState();
}

class _PdfBlockState() extends State<PdfBlock> {
  late Future<DownloadedFile> _file = widget.load();

  void _retry() => setState(() => _file = widget.load());

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      container: true,
      label: 'Aperçu PDF de ${widget.fileName}',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: p.surface,
          border: Border.all(color: p.border),
          borderRadius: BorderRadius.circular(14),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
                child: FutureBuilder<DownloadedFile>(
                  future: _file,
                  builder: (context, snapshot) => Row(
                    spacing: 10,
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: RegTone.danger.color(p).withValues(alpha: .1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 4,
                          ),
                          child: Text(
                            'PDF',
                            style: RegText.badge(context, RegTone.danger),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.fileName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: RegText.strong(context),
                            ),
                            Text(
                              [
                                if (snapshot.data case final file?)
                                  Formatters.fileSize(file.bytes.length),
                                'pièce scellée',
                              ].join(' · '),
                              style: RegText.tertiary(context),
                            ),
                          ],
                        ),
                      ),
                      QuickIcon(
                        icon: RentIcons.zoomIn,
                        tooltip: 'Agrandir',
                        onPressed: widget.onExpand,
                      ),
                    ],
                  ),
                ),
              ),
              Divider(height: 1, color: p.border),
              SizedBox(
                height: 500,
                child: FutureBuilder<DownloadedFile>(
                  future: _file,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          spacing: 8,
                          children: [
                            InlineMessage(
                              message: snapshot.error is ApiException
                                  ? ApiErrorText.of(
                                      snapshot.error! as ApiException,
                                    )
                                  : AsyncViewModel.genericFailure,
                            ),
                            RegButton(label: 'Réessayer', onPressed: _retry),
                          ],
                        ),
                      );
                    }
                    final file = snapshot.data;
                    if (file == null) {
                      return const Skeleton(
                        kind: SkeletonKind.document,
                        label: 'Chargement du document',
                      );
                    }
                    return PdfPreview(bytes: file.bytes);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
