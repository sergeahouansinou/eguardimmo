import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/display/display_list_view.dart';
import '../../../../../core/display/list_display_controller.dart';
import '../../../../../core/display/list_display_options.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/widgets/compact_row.dart';
import '../../../../../core/widgets/register_row.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../money_route_names.dart';
import '../banking_route_names.dart';
import '../models/bank_statement.dart';
import '../viewmodels/statements_viewmodels.dart';
import '../widgets/banking_common.dart';

class const StatementsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<StatementsViewModel>();
    final display = context.read<ListDisplayController<BankStatement>>();
    void open(BankStatement statement) => Navigator.pushNamed<Object?>(
      context,
      BankingRoutes.statement,
      arguments: ResourceArgs(statement.id),
    );
    return SubPageScaffold(
      title: 'Relevés importés',
      fallbackRoute: MoneyRoutes.bankAccounts,
      body: DisplayListView<BankStatement>(
        controller: display,
        state: viewModel.state,
        onRefresh: viewModel.load,
        emptyMessage: 'Aucun relevé importé.',
        itemBuilder: (context, statement, mode) {
          final period =
              'Du ${dayText(statement.periodFrom)} au ${dayText(statement.periodTo)}';
          final detail =
              '${statement.sourceLabel} · ${statement.linesImported} importée'
              '${statement.linesImported > 1 ? 's' : ''}';
          return switch (mode) {
            DisplayMode.compact => CompactRow(
              title: period,
              subtitle: detail,
              trailing: statement.isVoid ? 'Annulé' : null,
              onTap: () => open(statement),
            ),
            _ => RegisterRow(
              title: period,
              subtitle: detail,
              status: statement.isVoid
                  ? const StatusPill(label: 'Annulé', tone: PillTone.neutral)
                  : null,
              note: statement.closingBalance == null
                  ? null
                  : 'Solde ${statement.closingBalance!.text}',
              onTap: () => open(statement),
            ),
          };
        },
      ),
    );
  }
}
