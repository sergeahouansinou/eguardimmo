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
import '../models/bank_rule.dart';
import '../viewmodels/rules_viewmodels.dart';
import '../widgets/banking_common.dart';
import '../widgets/rule_summary.dart';

class const RulesScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<RulesViewModel>();
    final display = context.read<ListDisplayController<BankRule>>();
    final canWrite = canWriteDomain(context, MoneyDomain.banking);
    final currency = viewModel.state.dataOrNull?.currency;
    void open(BankRule rule) => Navigator.pushNamed<Object?>(
      context,
      BankingRoutes.rule,
      arguments: ItemArgs<BankRule>(rule),
    ).then((_) => viewModel.load());
    return SubPageScaffold(
      title: 'Règles de rapprochement',
      fallbackRoute: MoneyRoutes.bankAccounts,
      action: canWrite
          ? AppIconButton(
              icon: Icons.add_rounded,
              tooltip: 'Nouvelle règle',
              onPressed: () => Navigator.pushNamed<Object?>(
                context,
                BankingRoutes.rule,
              ).then((_) => viewModel.load()),
            )
          : null,
      body: DisplayListView<BankRule>(
        controller: display,
        state: viewModel.state.map((data) => data.rules),
        onRefresh: viewModel.load,
        emptyMessage:
            'Aucune règle : les mouvements sont proposés sans automatisme.',
        itemBuilder: (context, rule, mode) {
          final status = StatusPill(
            label: rule.active ? rule.action.label : 'Désactivée',
            tone: rule.active ? PillTone.info : PillTone.neutral,
          );
          final detail = ruleSummary(rule, currency);
          return switch (mode) {
            DisplayMode.compact => CompactRow(
              title: rule.name,
              subtitle: detail,
              trailing: rule.active ? null : 'Désactivée',
              onTap: () => open(rule),
            ),
            _ => RegisterRow(
              title: rule.name,
              subtitle: detail,
              status: status,
              onTap: () => open(rule),
            ),
          };
        },
      ),
    );
  }
}
