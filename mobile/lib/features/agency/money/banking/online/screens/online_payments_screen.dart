import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../../core/display/display_list_view.dart';
import '../../../../../../core/display/list_display_controller.dart';
import '../../../../../../core/display/list_display_options.dart';
import '../../../../../../core/routes/route_args.dart';
import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/widgets/app_button.dart';
import '../../../../../../core/widgets/app_icon_button.dart';
import '../../../../../../core/widgets/app_text_field.dart';
import '../../../../../../core/widgets/compact_row.dart';
import '../../../../../../core/widgets/register_row.dart';
import '../../../../../../core/widgets/ruled.dart';
import '../../../../../../core/widgets/stat_tile.dart';
import '../../../../../../core/widgets/status_pill.dart';
import '../../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../../../core/widgets/underline_tabs.dart';
import '../../../money_route_names.dart';
import '../../banking_route_names.dart';
import '../../widgets/banking_common.dart';
import '../models/online_payment.dart';
import '../viewmodels/online_viewmodels.dart';

class const OnlinePaymentsScreen({super.key}) extends StatefulWidget {
  @override
  State<OnlinePaymentsScreen> createState() => _OnlinePaymentsScreenState();
}

class _OnlinePaymentsScreenState() extends State<OnlinePaymentsScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<OnlinePaymentsViewModel>();
    final display = context.read<ListDisplayController<OnlinePayment>>();
    final data = viewModel.state.dataOrNull;
    return SubPageScaffold(
      title: 'Paiements en ligne',
      fallbackRoute: MoneyRoutes.bankAccounts,
      action: AppIconButton(
        icon: Icons.account_balance_outlined,
        tooltip: 'Compte d’encaissement',
        onPressed: () =>
            Navigator.pushNamed<Object?>(context, MoneyRoutes.paymentAccount),
      ),
      bottom: UnderlineTabs(
        labels: [
          for (final tab in OnlineTab.values)
            data == null
                ? tab.label
                : '${tab.label} (${data.tabs[tab.key] ?? 0})',
        ],
        selectedIndex: OnlineTab.values.indexOf(viewModel.tab),
        onChanged: (index) => viewModel.selectTab(OnlineTab.values[index]),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenGutter,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: AppTextField(
                    label: 'Rechercher',
                    placeholder: 'Ex. Dupont ou BAIL-2026-014',
                    controller: _search,
                    textInputAction: TextInputAction.search,
                    onSubmitted: viewModel.search,
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: AppButton(
                    label: 'Rechercher',
                    style: AppButtonStyle.ghost,
                    onPressed: () => viewModel.search(_search.text),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: DisplayListView<OnlinePayment>(
              controller: display,
              state: viewModel.state.map((data) => data.items),
              onRefresh: viewModel.load,
              emptyMessage: viewModel.query.isEmpty
                  ? 'Aucun règlement en ligne pour le moment.'
                  : 'Aucun règlement ne correspond à cette recherche.',
              header: [if (data != null) _Kpis(data: data)],
              itemBuilder: (context, payment, mode) {
                void open() => Navigator.pushNamed<Object?>(
                  context,
                  BankingRoutes.onlinePayment,
                  arguments: ItemArgs<OnlinePayment>(payment),
                );
                final who = payment.tenantName ?? payment.leaseReference;
                final detail = [
                  dayText(payment.createdAt.toLocal()),
                  payment.methodLabel,
                ].join(' · ');
                return switch (mode) {
                  DisplayMode.compact => CompactRow(
                    title: who,
                    subtitle: detail,
                    trailing: payment.amount.text,
                    onTap: open,
                  ),
                  _ => RegisterRow(
                    title: who,
                    amount: payment.amount.text,
                    subtitle: detail,
                    status: StatusPill(
                      label: payment.statusLabel,
                      tone: switch (payment.state) {
                        OnlineState.paid => PillTone.success,
                        OnlineState.processing => PillTone.info,
                        OnlineState.failed => PillTone.danger,
                        OnlineState.cancelled => PillTone.neutral,
                      },
                    ),
                    note: payment.place.isEmpty ? null : payment.place,
                    onTap: open,
                  ),
                };
              },
            ),
          ),
        ],
      ),
    );
  }
}

class const _Kpis({required final OnlinePaymentsData data})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final kpis = data.kpis;
    String count(int n) => '$n règlement${n > 1 ? 's' : ''}';
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: RuledGroup(
        children: [
          StatTilePair(
            left: StatTile(
              label: 'Encaissé ce mois',
              value: kpis.paidAmount.text,
              detail: count(kpis.paidCount),
            ),
            right: StatTile(
              label: 'En cours',
              value: kpis.processingAmount.text,
              detail: count(kpis.processingCount),
            ),
          ),
          StatTilePair(
            left: StatTile(
              label: 'Frais du mois',
              value: kpis.feesAmount.text,
              detail: kpis.feesPending == 0
                  ? null
                  : '${kpis.feesPending} à confirmer',
            ),
            right: StatTile(
              label: 'Échecs du mois',
              value: '${kpis.failedCount}',
            ),
          ),
        ],
      ),
    );
  }
}
