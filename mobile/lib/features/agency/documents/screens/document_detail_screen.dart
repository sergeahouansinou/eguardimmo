import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/media/media_repository.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/services/file_sharer.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/utils/formatters.dart';
import '../../org_ui/ag_badge.dart';
import '../../org_ui/ag_buttons.dart';
import '../../org_ui/ag_dock.dart';
import '../../org_ui/ag_file_icons.dart';
import '../../org_ui/ag_overlays.dart';
import '../../org_ui/ag_page.dart';
import '../../org_ui/ag_reg.dart';
import '../../org_ui/ag_style.dart';
import '../models/document_kinds.dart';
import '../models/document_presentation.dart';
import '../models/folder_models.dart';
import '../models/library_document.dart';
import '../services/agency_documents_service.dart';
import '../services/document_file_actions.dart';
import '../viewmodels/document_viewmodel.dart';
import '../viewmodels/library_viewmodel.dart';
import '../widgets/document_preview_card.dart';
import '../widgets/document_share_sheet.dart';

class const DocumentDetailScreen({super.key}) extends StatefulWidget {
  static const note =
      'Un document archivé n’est jamais supprimé : il reste consultable avec le filtre « archivés ».';

  @override
  State<DocumentDetailScreen> createState() => _DocumentDetailScreenState();
}

class _DocumentDetailScreenState() extends State<DocumentDetailScreen> {
  bool _downloading = false;

  Future<void> _download(DocumentViewModel viewModel) async {
    if (_downloading) return;
    final file = viewModel.document.file;
    final actions = DocumentFileActions(
      media: context.read<MediaRepository>(),
      sharer: context.read<FileSharer>(),
      organization: viewModel.organization,
    );
    setState(() => _downloading = true);
    final failure = await actions.share(file);
    if (!mounted) return;
    setState(() => _downloading = false);
    if (failure == null) {
      agToast(context, 'Téléchargement lancé : ${file.name}');
    } else {
      agToast(context, failure, warning: true);
    }
  }

  Future<void> _share() async {
    final target = await showDocumentShare(context);
    if (target == null || !mounted) return;
    agToast(context, target.unavailable, warning: true);
  }

  String _archiveMessage(LibraryDocument document) {
    final until = document.file.retentionUntil;
    final kept = until == null
        ? 'sans être supprimé'
        : 'conservé jusqu’au ${Formatters.dateLong(until.toLocal())}';
    return 'Il sera masqué de la bibliothèque mais $kept. Vous pourrez le restaurer à tout moment.';
  }

  Future<void> _toggleArchive(DocumentViewModel viewModel) async {
    final document = viewModel.document;
    final archive = !document.archived;
    if (archive) {
      final confirmed = await showAgConfirm(
        context,
        title: 'Archiver ce document ?',
        message: _archiveMessage(document),
        confirmLabel: 'Archiver',
        cancelLabel: 'Annuler',
        icon: AgFileIcons.archive,
      );
      if (!confirmed || !mounted) return;
    }
    final result = await (archive ? viewModel.archive() : viewModel.restore());
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        agToast(context, archive ? 'Document archivé' : 'Document restauré');
      case WriteRefused(:final message):
        agToast(context, message, warning: true);
      case WriteIgnored():
        break;
    }
  }

  void _openFolder(DocumentViewModel viewModel) {
    final subject = viewModel.document.subject;
    if (subject == null) return;
    Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyFolder,
      arguments: FolderArgs(subject: subject),
    );
  }

  Widget _title(LibraryDocument document) {
    final scan = document.file.scanStatus;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Semantics(
          header: true,
          child: Text(
            document.file.name,
            style: AgText.title.copyWith(fontSize: 15),
          ),
        ),
        AgBadges(
          badges: [
            AgBadge(label: document.kind.label, tone: AgTone.info),
            AgBadge(label: scan.label, tone: _scanTone(scan)),
            if (document.archived)
              const AgBadge(label: 'Archivé', tone: AgTone.neutral),
          ],
        ),
      ],
    );
  }

  AgTone _scanTone(ScanStatus status) => switch (status) {
    ScanStatus.clean => AgTone.ok,
    ScanStatus.pending => AgTone.warn,
    ScanStatus.unverifiable => AgTone.neutral,
    ScanStatus.infected => AgTone.error,
  };

  Widget _facts(LibraryDocument document) {
    final file = document.file;
    final retention = file.retentionUntil;
    final archivedAt = document.archivedAt;
    final overview = context
        .watch<DocumentsOverviewViewModel>()
        .state
        .dataOrNull;
    return AgCard(
      children: [
        AgKv(
          label: 'Format',
          value: '${file.typeLabel} · ${Formatters.fileSize(file.sizeBytes)}',
        ),
        AgKv(
          label: 'Rattaché à',
          value: documentSubject(document.subject, overview),
        ),
        AgKv(
          label: 'Ajouté le',
          value: Formatters.dateLong(document.createdAt.toLocal()),
        ),
        AgKv(
          label: 'Conservation',
          value: retention == null
              ? 'Aucune durée fixée'
              : 'Jusqu’au ${Formatters.dateLong(retention.toLocal())}',
        ),
        AgKv(
          label: 'État',
          value: archivedAt == null
              ? 'Actif'
              : 'Archivé le ${Formatters.dateLong(archivedAt.toLocal())}',
          ruled: false,
        ),
      ],
    );
  }

  Widget _dock(DocumentViewModel viewModel, {required bool canWrite}) {
    final document = viewModel.document;
    final readable = document.file.scanStatus.readable;
    return AgDock(
      primary: AgButton(
        label: 'Télécharger',
        icon: AgFileIcons.download,
        busy: _downloading,
        onPressed: readable ? () => _download(viewModel) : null,
      ),
      leading: [
        AgTextButton(
          label: 'Partager',
          icon: AgFileIcons.share,
          onPressed: _share,
        ),
      ],
      trailing: [
        if (canWrite)
          AgTextButton(
            label: document.archived ? 'Restaurer' : 'Archiver',
            icon: AgFileIcons.archive,
            onPressed: viewModel.busy ? null : () => _toggleArchive(viewModel),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<DocumentViewModel>();
    final access = context.watch<DocumentsAccessViewModel>();
    final document = viewModel.document;
    final file = document.file;
    final canWrite = access.state.dataOrNull?.write ?? false;
    final media = context.read<MediaRepository>();
    return AgPage(
      title: 'Document',
      dock: _dock(viewModel, canWrite: canWrite),
      children: [
        if (file.scanStatus.readable)
          DocumentPreviewCard(
            key: ValueKey(file.id),
            file: file,
            receivedAt: document.createdAt,
            load: () => media.document(
              AgencyDocumentsService.downloadPath(
                viewModel.organization,
                file.id,
              ),
            ),
          )
        else
          AgNote(
            text: file.scanStatus.detail,
            icon: AgIcons.warning,
            color: _scanTone(file.scanStatus).color,
          ),
        _title(document),
        _facts(document),
        if (document.description case final text?
            when text.trim().isNotEmpty) ...[
          const AgSection(title: 'Description'),
          Text(text, style: AgText.body),
        ],
        if (document.subject != null)
          Align(
            alignment: Alignment.centerLeft,
            child: AgTextButton(
              label: 'Voir le dossier',
              icon: AgFileIcons.file,
              onPressed: () => _openFolder(viewModel),
            ),
          ),
        const AgNote(text: DocumentDetailScreen.note),
      ],
    );
  }
}
