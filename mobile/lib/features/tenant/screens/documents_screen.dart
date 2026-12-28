import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/skeleton.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_controls.dart';
import '../../spaces/widgets/space_layout.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/document_entry.dart';
import '../viewmodels/documents_feed_viewmodel.dart';
import '../viewmodels/tenant_downloads_viewmodel.dart';
import '../widgets/document_entry_row.dart';

/// Écran 197 : « Mes documents ».
class const DocumentsScreen({super.key}) extends StatefulWidget {
  static bool matches(DocumentEntry e, DocumentCategory? category, String q) {
    if (category != null && e.category != category) return false;
    final needle = q.trim().toLowerCase();
    return needle.isEmpty || e.name.toLowerCase().contains(needle);
  }

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState() extends State<DocumentsScreen> {
  final _search = TextEditingController();
  DocumentCategory? _category;
  String? _open;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<DocumentsFeedViewModel>();
    final downloads = context.watch<TenantDownloadsViewModel>();
    final all = viewModel.state.dataOrNull ?? const <DocumentEntry>[];
    return SpaceRoot(
      subtitle: 'Espace locataire',
      title: 'Mes documents',
      titleAction: all.isEmpty
          ? null
          : StatusSelect<DocumentCategory?>(
              label: 'Catégories de documents',
              selected: _category,
              onSelected: (value) => setState(() {
                _category = value;
                _open = null;
              }),
              options: [
                StatusOption(value: null, label: 'Tous', count: all.length),
                for (final c in DocumentCategory.values)
                  StatusOption(
                    value: c,
                    label: c.label,
                    count: all.where((e) => e.category == c).length,
                  ),
              ],
            ),
      pinned: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
          child: SpSearch(
            controller: _search,
            hint: 'Rechercher un document…',
            label: 'Rechercher un document',
            onChanged: (_) => setState(() => _open = null),
          ),
        ),
      ],
      body: AsyncBody<List<DocumentEntry>>(
        skeleton: SkeletonKind.list,
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, _) {
          final shown = [
            for (final e in all)
              if (DocumentsScreen.matches(e, _category, _search.text)) e,
          ];
          return SpScroll(
            top: 10,
            onRefresh: viewModel.load,
            children: [
              const NoteLine(
                icon: SpIcons.info,
                text: 'Pièces partagées par l’agence, quittances, états des lieux et attestations d’assurance de vos baux.',
              ),
              if (downloads.error case final message?)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    message,
                    style: TextStyle(
                      fontSize: 12,
                      height: 16 / 12,
                      color: HomeColors.error,
                    ),
                  ),
                ),
              if (shown.isEmpty)
                SpEmpty(
                  icon: SpIcons.emptyDocuments,
                  title: 'Aucun document',
                  message: all.isEmpty
                      ? 'Aucun document n’a encore été partagé avec vous.'
                      : 'Aucun document ne correspond à cette catégorie ou à votre recherche.',
                  actions: [
                    if (all.isNotEmpty)
                      SpButton(
                        label: 'Voir tous les documents',
                        outline: true,
                        onPressed: () => setState(() {
                          _category = null;
                          _search.clear();
                        }),
                      ),
                  ],
                )
              else
                RegGroup(
                  children: [
                    for (final e in shown)
                      DocumentEntryRow(
                        key: ValueKey(e.key),
                        entry: e,
                        open: _open == e.key,
                        busy: downloads.isBusy(e.key),
                        onToggle: () => setState(
                          () => _open = _open == e.key ? null : e.key,
                        ),
                        onDownload: downloads.working
                            ? null
                            : (origin) => downloads.entry(e, origin: origin),
                      ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}
