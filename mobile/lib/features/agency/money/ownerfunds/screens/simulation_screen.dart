import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/state/idempotent_writes.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../money_route_names.dart';
import '../models/commands.dart';
import '../models/fee_simulation.dart';
import '../models/support.dart';
import '../viewmodels/fees_viewmodel.dart';
import '../widgets/simulation_form.dart';

class const SimulationScreen({super.key}) extends StatefulWidget {
  @override
  State<SimulationScreen> createState() => _SimulationScreenState();
}

class _SimulationScreenState() extends State<SimulationScreen> {
  String? _error;

  Future<void> _simulate(
    FeeSimulationViewModel model,
    FeeSimulationCommand command,
  ) async {
    setState(() => _error = null);
    final result = await model.simulate(command);
    if (!mounted) return;
    if (result case WriteRefused(:final message)) {
      setState(() => _error = message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<FeeSimulationViewModel>();
    final result = model.result;
    return SubPageScaffold(
      title: 'Simulation d’honoraires',
      fallbackRoute: MoneyRoutes.fees,
      body: AsyncBody<List<FeeMandate>>(
        state: model.state,
        onRetry: model.load,
        isEmpty: (mandates) => mandates.isEmpty,
        emptyMessage: 'Aucun mandat actif à simuler.',
        builder: (context, mandates) => ListView(
          padding: const EdgeInsets.all(AppSpacing.screenGutter),
          children: [
            const InlineMessage(
              message: 'Simulation seule : aucun honoraire n’est modifié ni facturé.',
              tone: PillTone.info,
            ),
            const SizedBox(height: AppSpacing.lg),
            SimulationForm(
              mandates: mandates,
              busy: model.busy,
              error: _error,
              onSimulate: (command) => _simulate(model, command),
            ),
            if (result != null) ...[
              const SizedBox(height: AppSpacing.xl),
              _Result(result: result),
            ],
          ],
        ),
      ),
    );
  }
}

class const _Result({required final FeeSimulation result})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (result.noClosedPeriod || result.months.isEmpty) {
      return const InlineMessage(
        message:
            'Aucun mois clos à comparer : la simulation n’a pas de résultat.',
        tone: PillTone.warning,
      );
    }
    final totals = result.totals;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Résultat'),
        if (totals != null)
          InfoCard(
            child: Column(
              children: [
                KeyValueRow(
                  label: 'Total simulé',
                  value: totals.simulatedTotal.text,
                  emphasized: true,
                ),
                if (totals.currentTotal != null)
                  KeyValueRow(
                    label: 'Total actuel',
                    value: totals.currentTotal!.text,
                  ),
                if (totals.differenceTotal != null)
                  KeyValueRow(
                    label: 'Écart',
                    value: totals.differenceTotal!.text,
                    tone: totals.differenceTotal!.minor > 0
                        ? PillTone.success
                        : PillTone.warning,
                  ),
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.lg),
        for (final month in result.months) ...[
          InfoCard(
            child: Column(
              children: [
                KeyValueRow(label: 'Mois', value: monthLabel(month.month)),
                KeyValueRow(label: 'Loyers', value: month.baseRent.text),
                KeyValueRow(label: 'Charges', value: month.baseCharges.text),
                if (month.current != null)
                  KeyValueRow(
                    label: 'Actuel TTC',
                    value: month.current!.total.text,
                  ),
                KeyValueRow(
                  label: 'Simulé TTC',
                  value: month.simulated.total.text,
                  emphasized: true,
                ),
                if (month.differenceTotal != null)
                  KeyValueRow(
                    label: 'Écart',
                    value: month.differenceTotal!.text,
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}
