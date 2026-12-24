import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/documents/document_viewer.dart';
import '../../../../../core/services/api_exception.dart';
import '../../../../../core/services/app_logger.dart';
import '../../../../../core/services/file_rejected_exception.dart';
import '../../../../../core/services/file_sharer.dart';
import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../services/accounting_export_service.dart';
import '../viewmodels/accounting_loader.dart';
import 'export_sheet.dart';

const _pdfLimit = 'Limité à 2 ans : réduisez la période ou exportez en CSV.';

/// Export du grand livre : le CSV part vers la feuille de partage, le PDF
/// s'ouvre dans l'aperçu. Renvoie le message de confirmation d'un CSV remis.
Future<String?> showLedgerExportSheet(
  BuildContext context, {
  required String summary,
  required String fileBase,
  required int periodDays,
  required ExportLoader load,
}) async {
  final choice = await showAppSheet<_Choice>(
    context,
    builder: (_) => _ExportContent(
      summary: summary,
      fileBase: fileBase,
      periodDays: periodDays,
      load: load,
    ),
  );
  if (choice == null || !context.mounted) return null;
  if (choice == _Choice.csv) return 'Export CSV prêt · $fileBase.csv';
  await showDocumentViewer(
    context,
    title: 'Grand livre',
    load: () => load(ExportFormat.pdf),
    fileName: '$fileBase.pdf',
  );
  return null;
}

enum _Choice() {
  csv,
  pdf,
}

class const _ExportContent({
  required final String summary,
  required final String fileBase,
  required final int periodDays,
  required final ExportLoader load,
}) extends StatefulWidget {
  @override
  State<_ExportContent> createState() => _ExportContentState();
}

class _ExportContentState() extends State<_ExportContent> {
  bool _busy = false;
  String? _error;

  Future<void> _shareCsv() async {
    if (_busy) return;
    final sharer = context.read<FileSharer>();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final file = await widget.load(ExportFormat.csv);
      await sharer.share(
        file.bytes,
        fileName: '${widget.fileBase}.csv',
        mimeType: ExportFormat.csv.mimeType,
      );
      if (mounted) Navigator.of(context).pop(_Choice.csv);
    } on ApiException catch (error) {
      _fail(AccountingLoader.describe(error));
    } on FileRejectedException catch (error) {
      _fail(error.message);
    } on Exception catch (error, stack) {
      const AppLogger().error('Export CSV', error: error, stack: stack);
      _fail(AsyncViewModel.genericFailure);
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final pdfAllowed = widget.periodDays <= ExportSheet.maxPdfDays;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Exporter le grand livre',
            style: theme.textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          widget.summary,
          style: theme.textTheme.bodyMedium?.copyWith(color: p.textMuted),
        ),
        const SizedBox(height: AppSpacing.md),
        _Option(
          icon: Icons.table_chart_outlined,
          title: 'CSV (universel)',
          detail: 'Toutes les écritures, ouvrable dans un tableur.',
          loading: _busy,
          onTap: _busy ? null : _shareCsv,
        ),
        _Option(
          icon: Icons.picture_as_pdf_outlined,
          title: 'PDF',
          detail: _pdfLimit,
          onTap: _busy || !pdfAllowed
              ? null
              : () => Navigator.of(context).pop(_Choice.pdf),
        ),
        if (_error case final message?) ...[
          const SizedBox(height: AppSpacing.sm),
          InlineMessage(message: message),
        ],
        _Option(
          icon: Icons.close_rounded,
          title: 'Fermer',
          onTap: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

class const _Option({
  required final IconData icon,
  required final String title,
  required final VoidCallback? onTap,
  final String? detail,
  final bool loading = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return Semantics(
      button: true,
      enabled: onTap != null,
      child: Opacity(
        opacity: onTap == null && !loading ? .45 : 1,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Row(
                children: [
                  loading
                      ? const SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(icon, size: 22, color: p.link),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: theme.textTheme.labelLarge),
                        if (detail case final detail?)
                          Text(
                            detail,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: p.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
