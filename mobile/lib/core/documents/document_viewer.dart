import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../media/image_viewer.dart';
import '../services/api_client.dart';
import '../services/api_exception.dart';
import '../services/file_rejected_exception.dart';
import '../services/file_sharer.dart';
import '../state/async_view_model.dart';
import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';
import '../utils/api_error_text.dart';
import '../utils/formatters.dart';
import '../utils/image_header.dart';
import '../widgets/app_icon_button.dart';
import '../widgets/inline_message.dart';
import '../widgets/skeleton.dart';
import 'pdf_preview.dart';
import 'pdf_renderer.dart';

typedef DocumentLoader = Future<DownloadedFile> Function();

/// Ouvre un document de l'API à plein écran : image (zoom), PDF (pages
/// défilantes, zoom) ou, pour tout autre type, partage et enregistrement par
/// la feuille du système.
Future<void> showDocumentViewer(
  BuildContext context, {
  required String title,
  required DocumentLoader load,
  String? fileName,
}) => Navigator.of(context, rootNavigator: true).push<void>(
  MaterialPageRoute<void>(
    fullscreenDialog: true,
    builder: (_) =>
        DocumentViewer(title: title, load: load, fileName: fileName),
  ),
);

class const DocumentViewer({
  super.key,
  required final String title,
  required final DocumentLoader load,
  final String? fileName,
}) extends StatefulWidget {
  @override
  State<DocumentViewer> createState() => _DocumentViewerState();
}

class _DocumentViewerState() extends State<DocumentViewer> {
  late Future<DownloadedFile> _file = widget.load();
  DownloadedFile? _loaded;

  void _retry() {
    setState(() {
      _file = widget.load();
    });
  }

  Future<void> _share(BuildContext context, DownloadedFile file) {
    final base = widget.fileName ?? file.fileName ?? widget.title;
    return context.read<FileSharer>().share(
      file.bytes,
      fileName: _withExtension(base, file),
      mimeType: file.contentType,
    );
  }

  static String _withExtension(String name, DownloadedFile file) {
    if (RegExp(r'\.[A-Za-z0-9]{2,5}$').hasMatch(name)) return name;
    final extension = switch (_kindOf(file)) {
      _Kind.pdf => 'pdf',
      _Kind.image => switch (ImageHeaders.parse(file.bytes)?.format) {
        ImageFormat.png => 'png',
        ImageFormat.webp => 'webp',
        _ => 'jpg',
      },
      _Kind.other => '',
    };
    return extension.isEmpty ? name : '$name.$extension';
  }

  static _Kind _kindOf(DownloadedFile file) {
    if (PdfRenderer.looksLikePdf(file.bytes)) return _Kind.pdf;
    if (ImageHeaders.parse(file.bytes) != null) return _Kind.image;
    return _Kind.other;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final loaded = _loaded;
    return Scaffold(
      backgroundColor: p.surfaceMuted,
      body: SafeArea(
        child: Column(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: p.navBackground,
                border: Border(bottom: BorderSide(color: p.border)),
              ),
              child: SizedBox(
                height: AppSpacing.headerBarHeight,
                child: Row(
                  children: [
                    const SizedBox(width: AppSpacing.xs),
                    AppIconButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Fermer',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          widget.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ),
                    AppIconButton(
                      icon: Icons.ios_share_rounded,
                      tooltip: 'Partager ou enregistrer',
                      onPressed: loaded == null
                          ? null
                          : () => _share(context, loaded),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                  ],
                ),
              ),
            ),
            Expanded(
              child: FutureBuilder<DownloadedFile>(
                future: _file,
                builder: (context, snapshot) {
                  if (snapshot.hasError) return _failure(snapshot.error);
                  final file = snapshot.data;
                  if (file == null) {
                    return const Skeleton(
                      kind: SkeletonKind.document,
                      label: 'Chargement du document',
                    );
                  }
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted && _loaded != file) {
                      setState(() => _loaded = file);
                    }
                  });
                  return switch (_kindOf(file)) {
                    _Kind.pdf => PdfPreview(bytes: file.bytes),
                    _Kind.image => ZoomableImage(
                      bytes: file.bytes,
                      semanticLabel: widget.title,
                    ),
                    _Kind.other => _OtherFile(
                      file: file,
                      name: widget.fileName ?? file.fileName ?? widget.title,
                      onShare: () => _share(context, file),
                    ),
                  };
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _failure(Object? error) {
    final message = switch (error) {
      FileRejectedException(:final message) => message,
      final ApiException failure => ApiErrorText.of(failure),
      _ => AsyncViewModel.genericFailure,
    };
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InlineMessage(message: message),
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _retry,
              child: const Text('Réessayer'),
            ),
          ),
        ],
      ),
    );
  }
}

enum _Kind() {
  pdf,
  image,
  other,
}

class const _OtherFile({
  required final DownloadedFile file,
  required final String name,
  required final VoidCallback onShare,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            Icons.insert_drive_file_outlined,
            size: 40,
            color: context.palette.textSubtle,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            name,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${file.contentType} · ${Formatters.fileSize(file.bytes.length)}',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Ce type de fichier ne s’affiche pas dans l’application.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: context.palette.textMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextButton(
            onPressed: onShare,
            child: const Text('Partager ou enregistrer'),
          ),
        ],
      ),
    );
  }
}
