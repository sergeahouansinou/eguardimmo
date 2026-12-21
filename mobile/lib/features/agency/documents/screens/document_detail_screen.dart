import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/documents/document_viewer.dart';
import '../../../../core/media/media_repository.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/services/api_exception.dart';
import '../../../../core/services/file_rejected_exception.dart';
import '../../../../core/services/file_sharer.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/api_error_text.dart';
import '../../../../core/widgets/action_row.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../core/widgets/write_reporting.dart';
import '../models/folder_models.dart';
import '../services/agency_documents_service.dart';
import '../viewmodels/document_viewmodel.dart';
import '../viewmodels/library_viewmodel.dart';
import '../widgets/document_facts.dart';
import '../widgets/document_row.dart';

class const DocumentDetailScreen({super.key}) extends StatefulWidget {
  @override
  State<DocumentDetailScreen> createState() => _DocumentDetailScreenState();
}

class _DocumentDetailScreenState()
    extends State<DocumentDetailScreen>
    with WriteReporting<DocumentDetailScreen> {
  static const archiveExplanation =
      'Archiver retire le document de la liste active sans l’effacer : il reste dans les archives, consultable et restaurable. L’application ne permet pas de supprimer définitivement un document.';

  bool _sharing = false;
  String? _fileError;

  DocumentLoader _loader(DocumentViewModel viewModel) {
    final media = context.read<MediaRepository>();
    final path = AgencyDocumentsService.downloadPath(
      viewModel.organization,
      viewModel.document.file.id,
    );
    return () => media.document(path);
  }

  void _open(DocumentViewModel viewModel) {
    final file = viewModel.document.file;
    setState(() => _fileError = null);
    showDocumentViewer(
      context,
      title: file.name,
      fileName: file.name,
      load: _loader(viewModel),
    );
  }

  Future<void> _share(DocumentViewModel viewModel) async {
    if (_sharing) return;
    final file = viewModel.document.file;
    final sharer = context.read<FileSharer>();
    final load = _loader(viewModel);
    setState(() {
      _sharing = true;
      _fileError = null;
    });
    String? failure;
    try {
      final downloaded = await load();
      await sharer.share(
        downloaded.bytes,
        fileName: file.name,
        mimeType: downloaded.contentType,
      );
    } on FileRejectedException catch (error) {
      failure = error.message;
    } on ApiException catch (error) {
      failure = ApiErrorText.of(error);
    } on Exception {
      failure = AsyncViewModel.genericFailure;
    }
    if (mounted) {
      setState(() {
        _sharing = false;
        _fileError = failure;
      });
    }
  }

  Future<void> _toggleArchive(DocumentViewModel viewModel) async {
    final archive = !viewModel.document.archived;
    final confirmed = await confirmAction(
      context,
      title: archive ? 'Archiver ce document ?' : 'Restaurer ce document ?',
      message: archive
          ? archiveExplanation
          : 'Le document revient dans la liste active.',
      confirmLabel: archive ? 'Archiver' : 'Restaurer',
      keepLabel: 'Annuler',
      destructive: archive,
    );
    if (!confirmed || !mounted) return;
    await report(
      archive ? viewModel.archive : viewModel.restore,
      archive ? 'Document archivé' : 'Document restauré',
    );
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

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<DocumentViewModel>();
    final access = context.watch<DocumentsAccessViewModel>();
    final overview = context
        .watch<DocumentsOverviewViewModel>()
        .state
        .dataOrNull;
    final document = viewModel.document;
    final file = document.file;
    final canWrite = access.state.dataOrNull?.write ?? false;
    return SubPageScaffold(
      title: 'Document',
      fallbackRoute: RouteName.agencyDocumentsHome,
      footer: canWrite
          ? AppButton(
              label: document.archived ? 'Restaurer' : 'Archiver',
              style: document.archived
                  ? AppButtonStyle.primary
                  : AppButtonStyle.dangerOutline,
              expanded: true,
              loading: viewModel.busy,
              onPressed: () => _toggleArchive(viewModel),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenGutter),
        children: [
          Text(file.name, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.xs),
          StatusPill(
            label: file.scanStatus.label,
            tone: scanTone(file.scanStatus),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (!file.scanStatus.readable) ...[
            InlineMessage(
              message: file.scanStatus.detail,
              tone: scanTone(file.scanStatus),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (document.archived) ...[
            const InlineMessage(
              message: 'Document archivé : il n’apparaît plus dans la liste active. Restaurez-le pour le retrouver.',
              tone: PillTone.info,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (writeError case final message?) ...[
            InlineMessage(message: message),
            const SizedBox(height: AppSpacing.md),
          ],
          if (_fileError case final message?) ...[
            InlineMessage(message: message),
            const SizedBox(height: AppSpacing.md),
          ],
          ActionRow(
            alignment: WrapAlignment.start,
            children: [
              TextButton.icon(
                onPressed: file.scanStatus.readable
                    ? () => _open(viewModel)
                    : null,
                icon: const Icon(
                  Icons.visibility_outlined,
                  size: AppSpacing.icon,
                ),
                label: const Text('Ouvrir l’aperçu'),
              ),
              TextButton.icon(
                onPressed: file.scanStatus.readable && !_sharing
                    ? () => _share(viewModel)
                    : null,
                icon: const Icon(
                  Icons.ios_share_rounded,
                  size: AppSpacing.icon,
                ),
                label: Text(
                  _sharing ? 'Préparation…' : 'Partager ou enregistrer',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          DocumentFacts(document: document, overview: overview),
          if (document.subject != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _openFolder(viewModel),
                icon: const Icon(
                  Icons.folder_open_outlined,
                  size: AppSpacing.icon,
                ),
                label: const Text('Voir le dossier'),
              ),
            ),
          ],
          if (document.description case final text?
              when text.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            Text('Description', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: AppSpacing.xs),
            Text(text, style: Theme.of(context).textTheme.bodyMedium),
          ],
          if (canWrite) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(
              archiveExplanation,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}
