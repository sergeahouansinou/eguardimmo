import 'package:flutter/material.dart';

import '../../../../core/documents/pdf_preview.dart';
import '../../../../core/services/api_client.dart';
import '../../../../core/services/api_exception.dart';
import '../../../../core/services/file_rejected_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/api_error_text.dart';
import '../../../../core/utils/formatters.dart';
import '../../org_ui/ag_async.dart';
import '../../org_ui/ag_style.dart';
import '../models/library_document.dart';

/// Aperçu d'un document sain dans la fiche : en-tête (nature, nom, poids, date
/// de dépôt) puis pages du PDF ou image. Le fichier vient du serveur par le
/// client authentifié ; les autres types n'ont pas d'aperçu en ligne.
class const DocumentPreviewCard({
  super.key,
  required final DocumentFile file,
  required final DateTime receivedAt,
  required final Future<DownloadedFile> Function() load,
}) extends StatefulWidget {
  static const previewHeight = 500.0;

  @override
  State<DocumentPreviewCard> createState() => _DocumentPreviewCardState();
}

class _DocumentPreviewCardState() extends State<DocumentPreviewCard> {
  late Future<DownloadedFile> _bytes = widget.load();

  void _retry() => setState(() => _bytes = widget.load());

  String _failure(Object? error) => switch (error) {
    FileRejectedException(:final message) => message,
    ApiException() => ApiErrorText.of(error),
    _ => AsyncViewModel.genericFailure,
  };

  @override
  Widget build(BuildContext context) {
    final file = widget.file;
    final label = file.isPdf
        ? 'PDF'
        : file.isImage
        ? 'IMG'
        : 'FICHIER';
    return Semantics(
      container: true,
      label: 'Aperçu de ${file.name}',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: EgBrightness.pick(
            const Color(0xFFF0F4F5),
            EgTokens.darkBgMuted,
          ),
          borderRadius: BorderRadius.circular(AgLayout.radius),
          border: Border.all(color: AgC.box),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AgLayout.radius - 1),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                color: AgC.card,
                padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
                child: Row(
                  spacing: 10,
                  children: [
                    Container(
                      width: 30,
                      height: 36,
                      alignment: Alignment.bottomCenter,
                      padding: const EdgeInsets.only(bottom: 4),
                      decoration: BoxDecoration(
                        border: Border.all(color: AgC.accent, width: 1.5),
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(3),
                          topRight: Radius.circular(9),
                          bottomLeft: Radius.circular(3),
                          bottomRight: Radius.circular(3),
                        ),
                      ),
                      child: Text(
                        label,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 9,
                          height: 10 / 9,
                          fontWeight: FontWeight.w700,
                          color: AgC.accent,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            file.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AgText.title.copyWith(fontSize: 13),
                          ),
                          Text(
                            '${Formatters.fileSize(file.sizeBytes)} · reçu du serveur le ${Formatters.dateLong(widget.receivedAt.toLocal())}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AgText.tiny,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const AgRuleLine(),
              SizedBox(
                height: DocumentPreviewCard.previewHeight,
                child: FutureBuilder<DownloadedFile>(
                  future: _bytes,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: AgFailure(
                          message: _failure(snapshot.error),
                          onRetry: _retry,
                        ),
                      );
                    }
                    final downloaded = snapshot.data;
                    if (downloaded == null) {
                      return const AgLoading(
                        height: DocumentPreviewCard.previewHeight,
                        rows: 1,
                        label: 'Préparation du document',
                      );
                    }
                    if (file.isPdf) {
                      return PdfPreview(bytes: downloaded.bytes);
                    }
                    return InteractiveViewer(
                      maxScale: 4,
                      child: Image.memory(
                        downloaded.bytes,
                        fit: BoxFit.contain,
                        semanticLabel: file.name,
                        errorBuilder: (_, _, _) => Center(
                          child: Text(
                            'Cet aperçu ne peut pas être affiché.',
                            style: AgText.caption,
                          ),
                        ),
                      ),
                    );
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

class const AgRuleLine({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      ColoredBox(color: AgC.box, child: const SizedBox(height: 1));
}
