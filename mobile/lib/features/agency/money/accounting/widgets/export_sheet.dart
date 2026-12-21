import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/documents/document_viewer.dart';
import '../../../../../core/services/api_client.dart';
import '../../../../../core/services/api_exception.dart';
import '../../../../../core/services/app_logger.dart';
import '../../../../../core/services/file_rejected_exception.dart';
import '../../../../../core/services/file_sharer.dart';
import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../services/accounting_export_service.dart';
import '../viewmodels/accounting_loader.dart';

typedef ExportLoader = Future<DownloadedFile> Function(ExportFormat format);

/// Exporte un état comptable : le PDF s'ouvre dans l'aperçu (partage depuis
/// l'aperçu), le CSV part directement vers la feuille de partage.
Future<void> showExportSheet(
  BuildContext context, {
  required String title,
  required String summary,
  required String fileBase,
  required ExportLoader load,
  required int periodDays,
}) async {
  final pdf = await showAppSheet<bool>(
    context,
    builder: (_) => ExportSheet(
      title: title,
      summary: summary,
      fileBase: fileBase,
      load: load,
      periodDays: periodDays,
    ),
  );
  if (pdf != true || !context.mounted) return;
  await showDocumentViewer(
    context,
    title: title,
    load: () => load(ExportFormat.pdf),
    fileName: '$fileBase.pdf',
  );
}

class const ExportSheet({
  super.key,
  required final String title,
  required final String summary,
  required final String fileBase,
  required final ExportLoader load,
  required final int periodDays,
}) extends StatefulWidget {
  static const maxPdfDays = 731;

  @override
  State<ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState() extends State<ExportSheet> {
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
      if (mounted) Navigator.of(context).pop(false);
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
    final pdfTooLong = widget.periodDays > ExportSheet.maxPdfDays;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(widget.title, style: theme.textTheme.titleLarge),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          widget.summary,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: context.palette.textMuted,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppButton(
          label: 'Voir le PDF',
          expanded: true,
          onPressed: _busy || pdfTooLong
              ? null
              : () => Navigator.of(context).pop(true),
        ),
        if (pdfTooLong) ...[
          const SizedBox(height: AppSpacing.sm),
          const InlineMessage(
            message: 'Période trop longue pour un PDF : réduisez la période ou exportez en CSV.',
            tone: PillTone.info,
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          label: 'Partager en CSV',
          style: AppButtonStyle.outline,
          expanded: true,
          loading: _busy,
          onPressed: _busy ? null : _shareCsv,
        ),
        if (_error case final message?) ...[
          const SizedBox(height: AppSpacing.md),
          InlineMessage(message: message),
        ],
      ],
    );
  }
}
