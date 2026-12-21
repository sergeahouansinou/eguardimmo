import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/services/api_exception.dart';
import '../../../../../core/services/app_logger.dart';
import '../../../../../core/services/file_sharer.dart';
import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../models/line_filters.dart';
import '../services/lines_export_service.dart';
import '../support/lines_csv.dart';
import '../viewmodels/accounting_loader.dart';

Future<void> exportLinesCsv(
  BuildContext context, {
  required String organization,
  required LineFilters filters,
}) => showAppSheet<void>(
  context,
  builder: (_) => _LinesCsvSheet(
    export: context.read<LinesExportService>(),
    organization: organization,
    filters: filters,
  ),
);

class const _LinesCsvSheet({
  required final LinesExportService export,
  required final String organization,
  required final LineFilters filters,
}) extends StatefulWidget {
  @override
  State<_LinesCsvSheet> createState() => _LinesCsvSheetState();
}

class _LinesCsvSheetState() extends State<_LinesCsvSheet> {
  bool _busy = false;
  String? _error;
  String? _notice;

  String get _fileName {
    final filters = widget.filters;
    final from = filters.from;
    final to = filters.to;
    final period = from == null || to == null
        ? 'toutes-dates'
        : '${Formatters.isoDate(from)}-${Formatters.isoDate(to)}';
    return 'lignes-journal-$period.csv';
  }

  Future<void> _share() async {
    if (_busy) return;
    final sharer = context.read<FileSharer>();
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      final collected = await widget.export.collect(
        widget.organization,
        widget.filters,
      );
      if (collected.lines.isEmpty) {
        _stop(notice: 'Aucune ligne à exporter pour ces filtres.');
        return;
      }
      await sharer.share(
        LinesCsv.encode(collected.lines),
        fileName: _fileName,
        mimeType: 'text/csv',
      );
      if (!mounted) return;
      if (collected.truncated) {
        _stop(
          notice:
              'Export limité à ${collected.lines.length} lignes sur ${collected.total} : '
              'réduisez la période ou ajoutez un filtre pour obtenir le reste.',
        );
      } else {
        Navigator.of(context).pop();
      }
    } on ApiException catch (error) {
      _stop(error: AccountingLoader.describe(error));
    } on Exception catch (error, stack) {
      const AppLogger().error(
        'Export CSV des lignes',
        error: error,
        stack: stack,
      );
      _stop(error: AsyncViewModel.genericFailure);
    }
  }

  void _stop({String? error, String? notice}) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
      _notice = notice;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text('Exporter les lignes', style: theme.textTheme.titleLarge),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Toutes les lignes correspondant aux filtres actuels sont réunies '
          'dans un fichier CSV (séparateur « ; », lisible dans Excel).',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: context.palette.textMuted,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppButton(
          label: 'Partager en CSV',
          expanded: true,
          loading: _busy,
          onPressed: _busy ? null : _share,
        ),
        if (_error case final message?) ...[
          const SizedBox(height: AppSpacing.md),
          InlineMessage(message: message),
        ],
        if (_notice case final message?) ...[
          const SizedBox(height: AppSpacing.md),
          InlineMessage(message: message, tone: PillTone.info),
        ],
      ],
    );
  }
}
