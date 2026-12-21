import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/display/display_list_view.dart';
import '../../../../../core/display/list_display_controller.dart';
import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/widgets/confirm_sheet.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../../core/widgets/write_reporting.dart';
import '../../viewmodels/money_access_viewmodel.dart';
import '../models/rent_access.dart';
import '../models/rent_receipt.dart';
import '../rent_route_names.dart';
import '../viewmodels/receipts_viewmodel.dart';
import '../widgets/batch_message.dart';
import '../widgets/rent_tiles.dart';

class const ReceiptsScreen({super.key}) extends StatefulWidget {
  @override
  State<ReceiptsScreen> createState() => _ReceiptsScreenState();
}

class _ReceiptsScreenState()
    extends State<ReceiptsScreen>
    with WriteReporting<ReceiptsScreen> {
  Future<void> _issuePending(ReceiptsViewModel viewModel) async {
    final confirmed = await confirmAction(
      context,
      title: 'Émettre les quittances en attente ?',
      message: 'Les quittances des échéances soldées qui n’en ont pas sont émises, 50 au plus par lot. Les paiements par chèque et les reprises restent à émettre échéance par échéance. Le locataire est notifié à chaque émission.',
      confirmLabel: 'Émettre les quittances',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (confirmed && mounted) {
      await report(viewModel.issuePending, 'Émission terminée.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ReceiptsViewModel>();
    final display = context.read<ListDisplayController<RentReceipt>>();
    final access = RentAccess(
      context.watch<MoneyAccessViewModel>().state.dataOrNull,
    );
    final data = viewModel.state.dataOrNull;
    return SubPageScaffold(
      title: 'Quittances',
      fallbackRoute: RouteName.agencyMoneyHome,
      action: access.canOperate
          ? TextButton(
              onPressed: viewModel.busy ? null : () => _issuePending(viewModel),
              child: const Text('Émettre en attente'),
            )
          : null,
      body: DisplayListView<RentReceipt>(
        controller: display,
        state: viewModel.state.map((data) => data.items),
        onRefresh: viewModel.load,
        emptyMessage: 'Aucune quittance émise pour le moment.',
        header: [
          const InlineMessage(
            message: 'Le locataire est notifié à l’émission de chaque quittance. Vous pouvez aussi partager le PDF depuis la fiche.',
            tone: PillTone.info,
          ),
          if (writeError case final message?) InlineMessage(message: message),
          if (viewModel.report case final batch?) BatchMessage(report: batch),
          if (data != null && data.truncated)
            const ListNotices(truncated: true, directoryFailed: false),
        ],
        itemBuilder: (context, receipt, mode) => receiptTile(
          context,
          receipt,
          mode,
          () => Navigator.pushNamed<Object?>(
            context,
            RentRoutes.receipt,
            arguments: ResourceArgs(receipt.id),
          ),
        ),
      ),
    );
  }
}
