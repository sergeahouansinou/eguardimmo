import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/display/display_list_view.dart';
import '../../../../../core/display/list_display_controller.dart';
import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../models/rows.dart';
import '../ownerfunds_route_names.dart';
import '../viewmodels/payout_requests_viewmodel.dart';
import '../widgets/hold_tiles.dart';
import '../widgets/owner_funds_parts.dart';
import '../widgets/payout_filter_chips.dart';

class const PayoutRequestsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final model = context.watch<PayoutRequestsViewModel>();
    return SubPageScaffold(
      title: 'Comptes de reversement',
      fallbackRoute: RouteName.agencyMoneyHome,
      body: DisplayListView<RequestRow>(
        controller: context.read<ListDisplayController<RequestRow>>(),
        state: model.state.map(
          (d) => [
            for (final r in d.requests) RequestRow(r, d.names.of(r.mandantId)),
          ],
        ),
        onRefresh: model.load,
        emptyMessage: 'Aucune demande de changement de compte avec ce statut.',
        header: [
          NamesNotice(notice: model.state.dataOrNull?.names.notice),
          RequestStatusChips(
            selected: model.status,
            onChanged: model.selectStatus,
          ),
        ],
        itemBuilder: (context, row, mode) => RequestTile(
          row: row,
          mode: mode,
          onOpen: () async {
            await Navigator.pushNamed<Object?>(
              context,
              OwnerFundsRoutes.request,
              arguments: NamedArgs(row.request, row.name),
            );
            if (context.mounted) await model.load();
          },
        ),
      ),
    );
  }
}
