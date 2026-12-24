import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/skeleton.dart';
import '../../sebook/widgets/home/home_toast.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_controls.dart';
import '../../spaces/widgets/space_layout.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/owner_document.dart';
import '../viewmodels/owner_documents_viewmodel.dart';
import '../widgets/document_row.dart';
import '../widgets/paper_empty.dart';

const List<DocumentCategory?> _choices = [
  null,
  DocumentCategory.mandate,
  DocumentCategory.statements,
  DocumentCategory.fiscal,
  DocumentCategory.diagnostics,
  DocumentCategory.insurance,
];

/// Écran 205 : documents partagés par l'agence.
class const OwnerDocumentsScreen({super.key}) extends StatefulWidget {
  @override
  State<OwnerDocumentsScreen> createState() => _OwnerDocumentsScreenState();
}

class _OwnerDocumentsScreenState() extends State<OwnerDocumentsScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _download(
    BuildContext context,
    OwnerPaperDocumentsViewModel viewModel,
    OwnerDocument document,
    Rect? origin,
  ) async {
    showHomeToast(context, 'Téléchargement lancé : ${document.title}');
    final failure = await viewModel.downloadDocument(document, origin: origin);
    if (!context.mounted || failure == null) return;
    showHomeToast(context, failure, warning: true);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<OwnerPaperDocumentsViewModel>();
    final visible = viewModel.visible;
    final documents = viewModel.state.dataOrNull ?? const <OwnerDocument>[];
    return SpaceRoot(
      subtitle: 'Espace propriétaire',
      title: 'Documents',
      pinned: [
        Padding(
          padding: const EdgeInsets.fromLTRB(26, 8, 26, 12),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: SpSearch(
                  controller: _search,
                  hint: 'Rechercher…',
                  label: 'Rechercher un document',
                  onChanged: viewModel.setQuery,
                ),
              ),
              if (documents.isNotEmpty)
                Flexible(
                  child: StatusSelect<int>(
                    label: 'Filtrer par type de document',
                    height: 40,
                    neutral: 0,
                    selected: _choices.indexOf(viewModel.category),
                    onSelected: (index) =>
                        viewModel.setCategory(_choices[index]),
                    options: [
                      for (var i = 0; i < _choices.length; i++)
                        StatusOption(
                          value: i,
                          label: _choices[i]?.label ?? 'Tous',
                          count: _choices[i] == null
                              ? documents.length
                              : documents
                                    .where((d) => d.category == _choices[i])
                                    .length,
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
      body: AsyncBody<List<OwnerDocument>>(
        skeleton: SkeletonKind.list,
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, all) => SpScroll(
          top: 0,
          gap: 12,
          onRefresh: viewModel.load,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              spacing: 12,
              children: [
                Flexible(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      '${visible.length} ${visible.length > 1 ? 'documents' : 'document'}',
                      style: SpText.support,
                    ),
                  ),
                ),
                Flexible(
                  child: Text(
                    'Classés par l’agence',
                    textAlign: TextAlign.right,
                    style: SpText.support,
                  ),
                ),
              ],
            ),
            if (visible.isEmpty)
              PaperEmpty(
                title: all.isEmpty
                    ? 'Aucun document partagé'
                    : 'Aucun document trouvé',
                message: all.isEmpty
                    ? 'L’agence n’a pas encore partagé de document avec vous.'
                    : 'Modifiez votre recherche ou le type de document.',
              )
            else
              RegGroup(
                children: [
                  for (final document in visible)
                    DocumentRow(
                      key: ValueKey(document.id),
                      document: document,
                      busy: viewModel.isBusy(document.id),
                      onDownload: viewModel.downloading
                          ? null
                          : (origin) =>
                                _download(context, viewModel, document, origin),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
