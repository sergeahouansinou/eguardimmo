import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/display/display_list_view.dart';
import '../../../../../core/display/list_display_controller.dart';
import '../../../../../core/display/list_display_options.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/widgets/app_icon_button.dart';
import '../../../../../core/widgets/compact_row.dart';
import '../../../../../core/widgets/register_row.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../models/money_access.dart';
import '../../money_route_names.dart';
import '../banking_route_names.dart';
import '../models/bank_enums.dart';
import '../models/bank_reconciliation.dart';
import '../viewmodels/reconciliations_viewmodels.dart';
import '../widgets/banking_common.dart';

class const ReconciliationsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ReconciliationsViewModel>();
    final display = context.read<ListDisplayController<BankReconciliation>>();
    final canWrite = canWriteDomain(context, MoneyDomain.banking);
    void open(BankReconciliation item) => Navigator.pushNamed<Object?>(
      context,
      BankingRoutes.reconciliation,
      arguments: ResourceArgs(item.id),
    );
    return SubPageScaffold(
      title: 'Rapprochements',
      fallbackRoute: MoneyRoutes.bankAccounts,
      action: canWrite
          ? AppIconButton(
              icon: Icons.add_rounded,
              tooltip: 'Nouveau rapprochement',
              onPressed: () => Navigator.pushNamed<Object?>(
                context,
                BankingRoutes.reconciliationBuild,
              ).then((_) => viewModel.load()),
            )
          : null,
      body: DisplayListView<BankReconciliation>(
        controller: display,
        state: viewModel.state,
        onRefresh: viewModel.load,
        emptyMessage: 'Aucun état de rapprochement.',
        itemBuilder: (context, item, mode) {
          final title = 'Arrêté au ${dayText(item.asOf)}';
          final gap = item.unexplainedDifference;
          final tone = switch (item.status) {
            ReconciliationStatus.validated => PillTone.success,
            ReconciliationStatus.draft => PillTone.warning,
            ReconciliationStatus.superseded => PillTone.neutral,
          };
          return switch (mode) {
            DisplayMode.compact => CompactRow(
              title: title,
              subtitle: item.status.label,
              trailing: gap.text,
              onTap: () => open(item),
            ),
            _ => RegisterRow(
              title: title,
              subtitle: 'Écart non expliqué : ${gap.text}',
              status: StatusPill(label: item.status.label, tone: tone),
              note: item.sourceLabel,
              onTap: () => open(item),
            ),
          };
        },
      ),
    );
  }
}
