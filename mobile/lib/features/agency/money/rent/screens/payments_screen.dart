import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/display/display_list_view.dart';
import '../../../../../core/display/list_display_controller.dart';
import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../../core/widgets/underline_tabs.dart';
import '../../viewmodels/money_access_viewmodel.dart';
import '../models/rent_access.dart';
import '../models/rent_rows.dart';
import '../rent_route_names.dart';
import '../viewmodels/payments_viewmodel.dart';
import '../widgets/batch_message.dart';
import '../widgets/rent_tiles.dart';

class const PaymentsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PaymentsViewModel>();
    final display = context.read<ListDisplayController<PaymentRow>>();
    final access = RentAccess(
      context.watch<MoneyAccessViewModel>().state.dataOrNull,
    );
    final data = viewModel.state.dataOrNull;
    return SubPageScaffold(
      title: 'Paiements',
      fallbackRoute: RouteName.agencyMoneyHome,
      bottom: UnderlineTabs(
        labels: [for (final filter in PaymentFilter.values) filter.label],
        selectedIndex: viewModel.filter.index,
        onChanged: (index) => viewModel.select(PaymentFilter.values[index]),
      ),
      footer: access.canRecord
          ? AppButton(
              label: 'Enregistrer un paiement',
              expanded: true,
              onPressed: () async {
                await Navigator.pushNamed<Object?>(
                  context,
                  RentRoutes.newPayment,
                );
                if (context.mounted) await viewModel.load();
              },
            )
          : null,
      body: DisplayListView<PaymentRow>(
        controller: display,
        state: viewModel.state.map((data) => data.items),
        onRefresh: viewModel.load,
        emptyMessage: 'Aucun paiement enregistré pour ces critères.',
        header: [
          if (data != null && (data.truncated || data.directoryFailed))
            ListNotices(
              truncated: data.truncated,
              directoryFailed: data.directoryFailed,
            ),
        ],
        itemBuilder: (context, row, mode) => paymentTile(
          context,
          row,
          mode,
          () => Navigator.pushNamed<Object?>(
            context,
            RentRoutes.payment,
            arguments: ResourceArgs(row.payment.id),
          ),
        ),
      ),
    );
  }
}
