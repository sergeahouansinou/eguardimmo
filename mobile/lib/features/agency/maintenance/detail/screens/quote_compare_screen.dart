import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/state_message.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../../core/widgets/write_reporting.dart';
import '../../../models/intervention_detail.dart';
import '../../../viewmodels/agency_access_viewmodels.dart';
import '../../../viewmodels/agency_intervention_viewmodel.dart';
import '../../../widgets/intervention_flows.dart';
import '../flows/quote_flows.dart';
import '../models/quote_comparison.dart';
import '../services/intervention_work_service.dart';
import '../viewmodels/intervention_work_actions.dart';
import '../widgets/detail_widgets.dart';
import '../widgets/quotes_tab.dart';

class const QuoteCompareScreen({super.key}) extends StatefulWidget {
  @override
  State<QuoteCompareScreen> createState() => _QuoteCompareScreenState();
}

class _QuoteCompareScreenState()
    extends State<QuoteCompareScreen>
    with WriteReporting<QuoteCompareScreen> {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AgencyInterventionViewModel>();
    final access = context.watch<AgencyAccessViewModel>();
    final canWrite = access.state.dataOrNull?.maintenanceWrite ?? false;
    final work = InterventionWorkActions(
      viewModel,
      context.read<InterventionWorkService>(),
    );
    final flows = InterventionFlows(
      viewModel,
      context.read<AgencySuppliersViewModel>(),
      report,
      work,
    );
    final quoteFlows = QuoteFlows(work, report, viewModel.load, viewModel.id);
    return SubPageScaffold(
      title: 'Comparer les devis',
      fallbackRoute: RouteName.agencyInterventions,
      body: AsyncBody<InterventionDetail>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, detail) {
          final rows = QuoteComparison.of(detail);
          if (rows.isEmpty) {
            return const StateMessage(
              message: 'Aucun devis à comparer pour le moment.',
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (writeError case final message?)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.screenGutter),
                  child: InlineMessage(message: message),
                ),
              Expanded(
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.all(AppSpacing.screenGutter),
                  itemCount: rows.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppSpacing.md),
                  itemBuilder: (context, index) => _CompareCard(
                    row: rows[index],
                    currency: detail.currency,
                    hasCeiling: detail.ceiling != null,
                    canAct: canWrite && !viewModel.busy,
                    onAccept: () =>
                        flows.acceptQuote(context, rows[index].quote),
                    onRefuse: () =>
                        quoteFlows.refuse(context, rows[index].quote),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class const _CompareCard({
  required final QuoteComparison row,
  required final String currency,
  required final bool hasCeiling,
  required final bool canAct,
  required final VoidCallback onAccept,
  required final VoidCallback onRefuse,
}) extends StatelessWidget {
  static const _width = 280.0;

  String _gap(int minor) => minor == 0
      ? 'Identique'
      : '${minor > 0 ? '+' : '−'} ${Formatters.money(minor.abs(), currency: currency)}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final quote = row.quote;
    return SizedBox(
      width: _width,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.xs,
          children: [
            Text(
              quote.supplierName ?? 'Prestataire',
              style: theme.textTheme.titleMedium,
            ),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                StatusPill(
                  label: quote.status.label,
                  tone: quoteTone(quote.status),
                ),
                if (row.isCheapest)
                  const StatusPill(label: 'Moins cher', tone: PillTone.success),
              ],
            ),
            MutedText(quote.reference),
            Text(
              '${quote.totalGross.text} TTC',
              style: theme.textTheme.titleLarge,
            ),
            if (quote.totalNet != null) MutedText('HT ${quote.totalNet!.text}'),
            MutedText(
              quote.proposedOn == null
                  ? 'Délai non précisé'
                  : 'Exécution proposée le ${Formatters.dateLong(quote.proposedOn!)}',
            ),
            if (quote.validUntil case final until?)
              MutedText('Valable jusqu’au ${Formatters.dateLong(until)}'),
            MutedText('Écart avec le moins cher : ${_gap(row.gapToCheapest)}'),
            MutedText(
              hasCeiling
                  ? 'Écart avec le plafond : ${_gap(row.gapToCeiling!)}'
                  : 'Pas de plafond fixé par le mandat',
            ),
            if (canAct && quote.status.acceptable)
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  AppButton(label: 'Accepter ce devis', onPressed: onAccept),
                  AppButton(
                    label: 'Refuser',
                    style: AppButtonStyle.outline,
                    onPressed: onRefuse,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
