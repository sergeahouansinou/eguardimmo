import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/display/display_list_view.dart';
import '../../../../../core/display/list_display_controller.dart';
import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../models/rows.dart';
import '../models/support.dart';
import '../ownerfunds_route_names.dart';
import '../viewmodels/fees_viewmodel.dart';
import '../widgets/hold_tiles.dart';
import '../widgets/owner_funds_parts.dart';
import '../widgets/payout_filter_chips.dart';

class const FeesScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final model = context.watch<FeesViewModel>();
    final access = ownerFundsAccessOf(context);
    return SubPageScaffold(
      title: 'Honoraires',
      fallbackRoute: RouteName.agencyMoneyHome,
      footer: access.canRead
          ? AppButton(
              label: 'Simuler un barème',
              expanded: true,
              onPressed: () => Navigator.pushNamed<Object?>(
                context,
                OwnerFundsRoutes.simulation,
              ),
            )
          : null,
      body: DisplayListView<FeeRow>(
        controller: context.read<ListDisplayController<FeeRow>>(),
        state: model.state.map(
          (d) => [for (final f in d.fees) FeeRow(f, d.names.of(f.mandantId))],
        ),
        onRefresh: model.load,
        emptyMessage: model.month == null
            ? 'Aucun honoraire calculé pour le moment.'
            : 'Aucun honoraire pour ${monthLabel(model.month!)}.',
        header: [
          NamesNotice(notice: model.state.dataOrNull?.names.notice),
          MonthChips(
            months: recentMonths(DateTime.now(), 6),
            selected: model.month,
            allowAll: true,
            onChanged: model.selectMonth,
          ),
        ],
        itemBuilder: (context, row, mode) => FeeTile(
          row: row,
          mode: mode,
          onOpen: () => Navigator.pushNamed<Object?>(
            context,
            OwnerFundsRoutes.fee,
            arguments: NamedArgs(row.fee, row.name),
          ),
        ),
      ),
    );
  }
}
