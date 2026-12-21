import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/models/money.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_icon_button.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/register_row.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/reports_board.dart';
import '../viewmodels/reports_board_viewmodel.dart';
import 'report_presentation.dart';

typedef ProduceMandant = void Function(String mandantId);

class const ReportsBoardPanel({
  super.key,
  required final ProduceMandant onProduce,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ReportsBoardViewModel>();
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: AppSpacing.xs,
          ),
          child: Row(
            children: [
              AppIconButton(
                icon: Icons.chevron_left_rounded,
                tooltip: 'Mois précédent',
                onPressed: () => viewModel.shift(-1),
              ),
              Expanded(
                child: Text(
                  viewModel.period.label,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              AppIconButton(
                icon: Icons.chevron_right_rounded,
                tooltip: 'Mois suivant',
                onPressed: () => viewModel.shift(1),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: viewModel.load,
            child: AsyncBody<ReportsBoard>(
              state: viewModel.state,
              onRetry: viewModel.load,
              isEmpty: (board) => board.rows.isEmpty,
              emptyMessage:
                  'Aucun mandat ne couvre cette période : rien à produire.',
              builder: (context, board) => ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppSpacing.screenGutter),
                children: [
                  _Counts(board.counts),
                  const SizedBox(height: AppSpacing.lg),
                  RuledColumn(
                    children: [
                      for (final row in board.rows)
                        _BoardRowItem(row: row, onProduce: onProduce),
                    ],
                  ),
                  if (board.totalNet case final Money net) ...[
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Net à reverser sur la période : ${net.text}',
                      style: theme.textTheme.labelLarge,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class const _Counts(final BoardCounts counts) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final style = Theme.of(context).textTheme.labelMedium
        ?.copyWith(color: p.textMuted);
    return Wrap(
      spacing: AppSpacing.lg,
      runSpacing: AppSpacing.xs,
      children: [
        Text('${counts.toGenerate} à produire', style: style),
        Text(
          '${counts.draft} brouillon${counts.draft > 1 ? 's' : ''}',
          style: style,
        ),
        Text(
          '${counts.generated} généré${counts.generated > 1 ? 's' : ''}',
          style: style,
        ),
        Text(
          '${counts.published} publié${counts.published > 1 ? 's' : ''}',
          style: style,
        ),
      ],
    );
  }
}

class const _BoardRowItem({
  required final BoardRow row,
  required final ProduceMandant onProduce,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final report = row.report;
    final detail = [
      '${row.unitCount} lot${row.unitCount > 1 ? 's' : ''}',
      if (row.collected case final Money collected)
        'encaissé ${collected.text}',
    ].join(' · ');
    return RegisterRow(
      title: row.mandantName,
      amount: row.net?.text,
      subtitle: detail,
      status: StatusPill(label: row.state.label, tone: boardTone(row.state)),
      note:
          report?.number ??
          (report?.scheduledFor == null
              ? null
              : Formatters.dateLong(report!.scheduledFor!.toLocal())),
      onTap: report == null
          ? () => onProduce(row.mandantId)
          : () => Navigator.pushNamed<Object?>(
              context,
              RouteName.agencyReport,
              arguments: ResourceArgs(report.id),
            ),
    );
  }
}
