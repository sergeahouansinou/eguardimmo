import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/media/media_repository.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/services/file_sharer.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/state/load_state.dart';
import '../../compliance/models/certificate.dart';
import '../../compliance/models/certificate_state.dart';
import '../../compliance/viewmodels/compliance_viewmodels.dart';
import '../../org_ui/ag_async.dart';
import '../../org_ui/ag_buttons.dart';
import '../../org_ui/ag_empty.dart';
import '../../org_ui/ag_file_icons.dart';
import '../../org_ui/ag_link_row.dart';
import '../../org_ui/ag_overlays.dart';
import '../../org_ui/ag_reg.dart';
import '../../org_ui/ag_search.dart';
import '../../org_ui/ag_style.dart';
import '../models/document_kinds.dart';
import '../models/document_presentation.dart';
import '../models/documents_access.dart';
import '../models/documents_overview.dart';
import '../models/library_document.dart';
import '../services/agency_documents_service.dart';
import '../services/document_file_actions.dart';
import '../services/document_file_picker.dart';
import '../services/subject_search_service.dart';
import '../viewmodels/deposit_viewmodel.dart';
import '../viewmodels/library_viewmodel.dart';
import '../widgets/certificate_tile.dart';
import '../widgets/document_actions_sheet.dart';
import '../widgets/document_filter_sheet.dart';
import '../widgets/document_tile.dart';
import '../widgets/document_upload_sheet.dart';
import '../widgets/documents_page.dart';

class const DocumentsHomeScreen({super.key}) extends StatefulWidget {
  static const readOnly =
      'Lecture seule : votre rôle ne permet pas de déposer ni d’archiver des documents.';

  @override
  State<DocumentsHomeScreen> createState() => _DocumentsHomeScreenState();
}

class _DocumentsHomeScreenState() extends State<DocumentsHomeScreen> {
  static const _certificateStates = <CertificateState?>[
    null,
    CertificateState.valid,
    CertificateState.toRenew,
    CertificateState.expired,
  ];

  final _search = TextEditingController();
  int _tab = 0;
  int _category = 0;
  int _certificateState = 0;
  DocumentFilters _filters = (subject: SubjectFilter.all, withArchived: false);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _openDocument(LibraryDocument document) async {
    final library = context.read<LibraryViewModel>();
    await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyDocument,
      arguments: ItemArgs(document),
    );
    if (mounted) await library.load();
  }

  Future<void> _openCertificate(Certificate certificate) async {
    final compliance = context.read<ComplianceViewModel>();
    await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyCertificate,
      arguments: ResourceArgs(certificate.id),
    );
    if (mounted) await compliance.load();
  }

  Future<void> _applyFilters() async {
    final library = context.read<LibraryViewModel>();
    final chosen = await showDocumentFilters(context, current: _filters);
    if (chosen == null || !mounted) return;
    setState(() => _filters = chosen);
    await library.showWithArchived(chosen.withArchived);
  }

  Future<void> _more(LibraryDocument document, {required bool canWrite}) async {
    final action = await showDocumentActions(
      context,
      document: document,
      canWrite: canWrite,
    );
    if (action == null || !mounted) return;
    switch (action) {
      case DocumentAction.open:
        await _openDocument(document);
      case DocumentAction.download:
        await _download(document);
      case DocumentAction.archive:
        await _archive(document, archived: true);
      case DocumentAction.restore:
        await _archive(document, archived: false);
    }
  }

  Future<void> _download(LibraryDocument document) async {
    final file = document.file;
    if (!file.scanStatus.readable) {
      agToast(
        context,
        file.scanStatus == ScanStatus.pending
            ? 'Fichier non disponible : analyse en cours'
            : 'Fichier non disponible : ${file.scanStatus.label.toLowerCase()}',
        warning: true,
      );
      return;
    }
    final actions = DocumentFileActions(
      media: context.read<MediaRepository>(),
      sharer: context.read<FileSharer>(),
      organization: context.read<LibraryViewModel>().organization,
    );
    final failure = await actions.share(file);
    if (!mounted) return;
    if (failure == null) {
      agToast(context, 'Téléchargement lancé : ${file.name}');
    } else {
      agToast(context, failure, warning: true);
    }
  }

  Future<void> _archive(
    LibraryDocument document, {
    required bool archived,
  }) async {
    final result = await context.read<LibraryViewModel>().setArchived(
      document,
      archived: archived,
    );
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        agToast(context, archived ? 'Document archivé' : 'Document restauré');
      case WriteRefused(:final message):
        agToast(context, message, warning: true);
      case WriteIgnored():
        break;
    }
  }

  Future<void> _upload() async {
    final library = context.read<LibraryViewModel>();
    final created = await showDocumentUpload(
      context,
      deposit: DepositViewModel(
        context.read<AgencyDocumentsService>(),
        library.organization,
      ),
      picker: context.read<DocumentFilePicker>(),
      subjects: context.read<SubjectSearchService>(),
      clock: context.read<AppClock>(),
    );
    if (created == null || !mounted) return;
    setState(() => _tab = 0);
    agToast(context, 'Document ajouté : ${created.file.name}');
    await Future.wait([
      library.load(),
      context.read<DocumentsOverviewViewModel>().load(),
    ]);
  }

  List<LibraryDocument> _visible(List<LibraryDocument> items) {
    final query = _search.text.trim().toLowerCase();
    final overview = context
        .read<DocumentsOverviewViewModel>()
        .state
        .dataOrNull;
    return [
      for (final document in items)
        if (_filters.subject.accepts(document.subject) &&
            (_category == 0 ||
                categoryOf(document.kind) ==
                    libraryCategories[_category - 1]) &&
            (query.isEmpty ||
                '${document.file.name} ${documentSubject(document.subject, overview)}'
                    .toLowerCase()
                    .contains(query)))
          document,
    ];
  }

  List<int?> _categoryCounts(List<LibraryDocument> items) => [
    null,
    for (final category in libraryCategories)
      items.where((d) => categoryOf(d.kind) == category).length,
  ];

  Widget _library(LibraryViewModel library, {required bool canWrite}) {
    final overview = context
        .watch<DocumentsOverviewViewModel>()
        .state
        .dataOrNull;
    return AgAsync(
      state: library.state,
      onRetry: library.load,
      builder: (context, page) {
        final shown = _visible(page.items);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AgLayout.gap,
          children: [
            if (shown.isEmpty)
              const AgEmpty(
                title: 'Aucun document',
                message: 'Modifiez votre recherche ou vos filtres.',
                icon: AgFileIcons.documentsEmpty,
              )
            else
              AgReg(
                padded: false,
                children: [
                  for (final document in shown)
                    DocumentTile(
                      document: document,
                      overview: overview,
                      onOpen: () => _openDocument(document),
                      onMore: () => _more(document, canWrite: canWrite),
                    ),
                ],
              ),
            if (library.loadMoreError case final message?)
              AgFailure(message: message, onRetry: library.loadMore),
            if (library.hasMore)
              Center(
                child: AgTextButton(
                  label: library.loadingMore ? 'Chargement…' : 'Afficher plus',
                  onPressed: library.loadingMore ? null : library.loadMore,
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _certificates(ComplianceViewModel compliance) {
    return AgAsync(
      state: compliance.state,
      onRetry: compliance.load,
      builder: (context, data) {
        final wanted = _certificateStates[_certificateState];
        final shown = [
          for (final certificate in data.certificates)
            if (certificate.isCurrent &&
                (wanted == null || certificate.state == wanted))
              certificate,
        ]..sort((a, b) => a.state.urgency.compareTo(b.state.urgency));
        if (shown.isEmpty) {
          return const AgEmpty(
            title: 'Aucun certificat',
            message: 'Aucun certificat ne correspond à ce filtre.',
            icon: AgFileIcons.certificatesEmpty,
          );
        }
        return AgReg(
          padded: false,
          children: [
            for (final certificate in shown)
              CertificateTile(
                certificate: certificate,
                onTap: () => _openCertificate(certificate),
              ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryViewModel>();
    final overview = context.watch<DocumentsOverviewViewModel>();
    final access = context.watch<DocumentsAccessViewModel>();
    final compliance = context.watch<ComplianceViewModel>();
    final canWrite = access.state.dataOrNull?.write ?? false;
    final readOnly = access.state.dataOrNull?.write == false;
    final onLibrary = _tab == 0;
    final categoryCounts = _categoryCounts(
      library.items.where((d) => _filters.withArchived || !d.archived).toList(),
    );
    final filtered =
        _filters.subject != SubjectFilter.all || _filters.withArchived;
    return DocumentsPage(
      selectedTab: _tab,
      onTab: (index) => setState(() => _tab = index),
      pinned: !onLibrary
          ? null
          : Row(
              spacing: 8,
              children: [
                Expanded(
                  child: AgSearchField(
                    controller: _search,
                    placeholder: 'Rechercher un document…',
                    semanticLabel: 'Rechercher un document',
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                AgIconButton(
                  icon: AgIcons.filter,
                  label: filtered ? 'Filtres actifs' : 'Filtres',
                  color: filtered ? AgC.accent : null,
                  onPressed: _applyFilters,
                ),
              ],
            ),
      actions: [
        if (canWrite)
          AgIconButton(
            icon: AgIcons.plus,
            label: 'Ajouter un document',
            onPressed: _upload,
          ),
      ],
      titleTrailing: onLibrary
          ? AgStatusSelect(
              labels: const [
                'Tous',
                'Mandats',
                'Baux',
                'Diagnostics',
                'Photos',
                'Autres',
              ],
              selected: _category,
              counts: categoryCounts,
              semanticLabel: 'Catégorie',
              onSelected: (index) => setState(() => _category = index),
            )
          : AgStatusSelect(
              labels: const ['Tous', 'Valides', 'À renouveler', 'Expirés'],
              selected: _certificateState,
              semanticLabel: 'État',
              onSelected: (index) => setState(() => _certificateState = index),
            ),
      onRefresh: () async {
        if (onLibrary) {
          await Future.wait([library.load(), overview.load(), access.load()]);
        } else {
          await compliance.load();
        }
      },
      children: [
        if (readOnly)
          const AgNote(text: DocumentsHomeScreen.readOnly)
        else if (access.state case Failed<DocumentsAccess>(:final message))
          AgFailure(
            message: 'Droits indisponibles : $message',
            onRetry: access.load,
          ),
        if (onLibrary) ...[
          if (overview.state case Failed<DocumentsOverview>(:final message))
            AgFailure(
              message: 'Noms des rattachements indisponibles : $message',
              onRetry: overview.load,
            ),
          _library(library, canWrite: canWrite),
          AgReg(
            padded: false,
            children: [
              AgLinkRow(
                icon: AgFileIcons.file,
                label: 'Dossiers',
                hint: 'Documents par bail, lot ou mandat',
                onTap: () => Navigator.pushNamed<Object?>(
                  context,
                  RouteName.agencyFolders,
                ),
              ),
              AgLinkRow(
                icon: AgFileIcons.certificatesEmpty,
                label: 'Conformité et diagnostics',
                hint: 'Pièces, échéances et obligations',
                onTap: () => Navigator.pushNamed<Object?>(
                  context,
                  RouteName.agencyCompliance,
                ),
              ),
            ],
          ),
        ] else
          _certificates(compliance),
      ],
    );
  }
}
