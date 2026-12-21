import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/display/display_list_view.dart';
import '../../../../../core/display/list_display_controller.dart';
import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/register_row.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../../core/widgets/underline_tabs.dart';
import '../../money_route_names.dart';
import '../models/rent_overview.dart';
import '../rent_route_names.dart';
import '../viewmodels/rent_overview_viewmodel.dart';
import '../widgets/batch_message.dart';
import '../widgets/month_bar.dart';
import '../widgets/rent_tiles.dart';

class const RentOverviewScreen({super.key}) extends StatelessWidget {
  static const _labels = ['Toutes', 'Impayées', 'Quittances à émettre'];

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<RentOverviewViewModel>();
    final display = context.read<ListDisplayController<OverviewRow>>();
    final data = viewModel.state.dataOrNull;
    final counts = data == null
        ? null
        : [data.tabs.all, data.tabs.unpaid, data.tabs.receiptsPending];
    return SubPageScaffold(
      title: 'Loyers du mois',
      fallbackRoute: RouteName.agencyMoneyHome,
      bottom: Column(
        children: [
          MonthBar(month: viewModel.month, onShift: viewModel.shiftMonth),
          UnderlineTabs(
            labels: [
              for (var i = 0; i < _labels.length; i++)
                counts == null ? _labels[i] : '${_labels[i]} (${counts[i]})',
            ],
            selectedIndex: viewModel.tab,
            onChanged: viewModel.selectTab,
          ),
        ],
      ),
      body: DisplayListView<OverviewRow>(
        controller: display,
        state: viewModel.state.map((data) => data.rows),
        onRefresh: viewModel.load,
        emptyMessage: 'Aucune échéance pour cette période et cet onglet.',
        header: [
          if (data != null) ...[
            _Totals(kpis: data.kpis),
            if (data.kpis.dueToCall > 0) _DueToCall(count: data.kpis.dueToCall),
            if (data.truncated)
              const ListNotices(truncated: true, directoryFailed: false),
          ],
        ],
        itemBuilder: (context, row, mode) => overviewTile(
          context,
          row,
          mode,
          () => Navigator.pushNamed<Object?>(
            context,
            RentRoutes.installment,
            arguments: ResourceArgs(row.id),
          ),
        ),
      ),
    );
  }
}

class const _Totals({required final OverviewKpis kpis})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final rate = kpis.ratePercent;
    return InfoCard(
      child: Column(
        children: [
          KeyValueRow(
            label: 'Appelé (${kpis.calledCount})',
            value: kpis.called.text,
          ),
          KeyValueRow(
            label: rate == null ? 'Encaissé' : 'Encaissé ($rate %)',
            value: kpis.collected.text,
          ),
          KeyValueRow(
            label: 'Reste dû (${kpis.outstandingCount})',
            value: kpis.outstanding.text,
            emphasized: true,
          ),
        ],
      ),
    );
  }
}

class const _DueToCall({required final int count}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RegisterRow(
    title: '$count avis d’échéance à émettre',
    subtitle: 'Échéances à venir dont l’avis est dû',
    icon: Icons.outgoing_mail,
    iconTone: PillTone.warning,
    onTap: () =>
        Navigator.pushNamed<Object?>(context, MoneyRoutes.installments),
  );
}
