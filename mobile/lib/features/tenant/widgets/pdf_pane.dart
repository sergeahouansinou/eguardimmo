import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/documents/pdf_preview.dart';
import '../../../core/services/api_exception.dart';
import '../../../core/utils/api_error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/skeleton.dart';
import '../../spaces/widgets/space_controls.dart';
import '../../spaces/widgets/space_style.dart';

/// Aperçu PDF encadré : pastille « PDF », nom, taille, puis les pages.
/// Trois états : chargement, aperçu, échec avec « Réessayer ».
class const PdfPane({
  super.key,
  required final String fileName,
  required final String source,
  required final Future<Uint8List> Function() load,
  final double height = 500,
}) extends StatefulWidget {
  @override
  State<PdfPane> createState() => _PdfPaneState();
}

class _PdfPaneState() extends State<PdfPane> {
  late Future<Uint8List> _bytes = widget.load();

  void _retry() => setState(() => _bytes = widget.load());

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: HomeColors.white,
        border: Border.all(color: SpColors.line),
        borderRadius: BorderRadius.circular(14),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: FutureBuilder<Uint8List>(
          future: _bytes,
          builder: (context, snapshot) {
            final data = snapshot.data;
            final meta = data == null
                ? widget.source
                : '${Formatters.fileSize(data.length)} · ${widget.source}';
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    spacing: 10,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: SpColors.errorTint,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'PDF',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: HomeColors.error,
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
                              style: SpText.strong,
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
                    ],
                  ),
                ),
                SizedBox(
                  height: widget.height,
                  child: switch (snapshot) {
                    AsyncSnapshot(hasData: true, :final data?) => PdfPreview(
                      bytes: data,
                    ),
                    AsyncSnapshot(hasError: true, :final error) => Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: 8,
                        children: [
                          Text(
                            error is ApiException
                                ? ApiErrorText.of(error)
                                : 'Le document n’a pas pu être chargé.',
                            textAlign: TextAlign.center,
                            style: SpText.support,
                          ),
                          SpTextButton(label: 'Réessayer', onPressed: _retry),
                        ],
                      ),
                    ),
                    _ => const Skeleton(kind: SkeletonKind.document),
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
