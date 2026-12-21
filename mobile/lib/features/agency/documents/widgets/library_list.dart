import 'package:flutter/material.dart';

import '../../../../core/display/list_display_controller.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../models/documents_overview.dart';
import '../models/library_document.dart';
import '../viewmodels/library_viewmodel.dart';
import 'document_row.dart';
import 'paged_display_list.dart';

/// Liste de la bibliothèque (accueil ou dossier) : ouvre la fiche d'une pièce
/// et recharge la liste au retour : la fiche a pu archiver ou restaurer.
class const LibraryList({
  super.key,
  required final LibraryViewModel viewModel,
  required final ListDisplayController<LibraryDocument> display,
  required final String emptyMessage,
  required final Future<void> Function() onReturned,
  final DocumentsOverview? overview,
  final bool showSubject = true,
}) extends StatelessWidget {
  Future<void> _open(BuildContext context, LibraryDocument document) async {
    await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyDocument,
      arguments: ItemArgs(document),
    );
    await onReturned();
  }

  @override
  Widget build(BuildContext context) => PagedDisplayList<LibraryDocument>(
    controller: display,
    state: viewModel.state.map((page) => page.items),
    onRefresh: viewModel.load,
    emptyMessage: emptyMessage,
    hasMore: viewModel.hasMore,
    loadingMore: viewModel.loadingMore,
    loadMoreError: viewModel.loadMoreError,
    onLoadMore: viewModel.loadMore,
    noMatchMessage: 'Aucun document ne correspond à ces critères.',
    itemBuilder: (context, document, mode) => DocumentRow(
      document: document,
      mode: mode,
      overview: overview,
      showSubject: showSubject,
      onTap: () => _open(context, document),
    ),
  );
}
