import 'package:flutter/material.dart';

import '../../../core/documents/pdf_preview.dart';
import '../../../core/services/api_client.dart';
import '../../../core/theme/brightness.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/planche/planche.dart';
import '../models/lease_signature.dart';

/// Section `.pdf` : en-tête (pastille PDF, nom, méta, agrandir) puis le vrai
/// PDF figé du serveur, dans un cadre de 320 px de haut (500 px agrandi).
class const SignatureDocumentFrame({
  super.key,
  required final LeaseSignature signature,
  required final Future<DownloadedFile> document,
  required final VoidCallback onRetry,
}) extends StatefulWidget {
  static const collapsedHeight = 320.0;
  static const expandedHeight = 500.0;

  @override
  State<SignatureDocumentFrame> createState() => _SignatureDocumentFrameState();
}

class _SignatureDocumentFrameState() extends State<SignatureDocumentFrame> {
  bool _expanded = false;

  String get _meta {
    final document = widget.signature.document;
    final pages = document.pages;
    return [
      ?(pages == null ? null : '$pages page${pages > 1 ? 's' : ''}'),
      Formatters.fileSize(document.sizeBytes),
      'envoyé par ${widget.signature.facts.landlordName}',
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final document = widget.signature.document;
    return Semantics(
      container: true,
      label: 'Aperçu PDF de ${document.name}',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: EgBrightness.pick(
            const Color(0xFFF0F4F5),
            EgTokens.darkBgMuted,
          ),
          border: Border.symmetric(
            horizontal: BorderSide(color: PlancheColors.border),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ColoredBox(
              color: PlancheColors.card,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                child: Row(
                  spacing: 10,
                  children: [
                    const _PdfBadge(),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            document.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: PlancheText.t1.copyWith(
                              fontSize: 13,
                              height: 17 / 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(_meta, style: PlancheText.t3),
                        ],
                      ),
                    ),
                    PlancheIconButton(
                      icon: _expanded
                          ? PlancheIcons.zoomOut
                          : PlancheIcons.zoomIn,
                      label: _expanded ? 'Ajuster à la page' : 'Agrandir',
                      onPressed: () => setState(() => _expanded = !_expanded),
                    ),
                  ],
                ),
              ),
            ),
            Divider(height: 1, thickness: 1, color: PlancheColors.border),
            SizedBox(
              height: _expanded
                  ? SignatureDocumentFrame.expandedHeight
                  : SignatureDocumentFrame.collapsedHeight,
              child: FutureBuilder<DownloadedFile>(
                future: widget.document,
                builder: (context, snapshot) {
                  final file = snapshot.data;
                  if (file != null) return PdfPreview(bytes: file.bytes);
                  if (snapshot.hasError) {
                    return Center(
                      child: PlancheErrorState(
                        message: 'Le document n’a pas pu être chargé. Vérifiez votre connexion et réessayez.',
                        onRetry: widget.onRetry,
                      ),
                    );
                  }
                  return const Center(child: CircularProgressIndicator());
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class const _PdfBadge() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: 30,
        height: 36,
        alignment: Alignment.bottomCenter,
        padding: const EdgeInsets.only(bottom: 4),
        decoration: BoxDecoration(
          border: Border.all(color: PlancheColors.accentDark, width: 1.5),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(3),
            topRight: Radius.circular(9),
            bottomLeft: Radius.circular(3),
            bottomRight: Radius.circular(3),
          ),
        ),
        child: Text(
          'PDF',
          style: TextStyle(
            fontSize: 9,
            height: 10 / 9,
            fontWeight: FontWeight.w700,
            color: PlancheColors.accentDark,
          ),
        ),
      ),
    );
  }
}
