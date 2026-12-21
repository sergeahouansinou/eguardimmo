import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/display/display_list_view.dart';
import '../../../../../core/display/list_display_controller.dart';
import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/confirm_sheet.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../../core/widgets/underline_tabs.dart';
import '../../../../../core/widgets/write_reporting.dart';
import '../../viewmodels/money_access_viewmodel.dart';
import '../models/rent_access.dart';
import '../models/rent_rows.dart';
import '../rent_route_names.dart';
import '../services/rent_read_service.dart';
import '../viewmodels/installments_viewmodel.dart';
import '../viewmodels/lease_search_viewmodel.dart';
import '../widgets/batch_message.dart';
import '../widgets/lease_search_sheet.dart';
import '../widgets/period_sheet.dart';
import '../widgets/rent_tiles.dart';

class const InstallmentsScreen({super.key}) extends StatefulWidget {
  @override
  State<InstallmentsScreen> createState() => _InstallmentsScreenState();
}

class _InstallmentsScreenState()
    extends State<InstallmentsScreen>
    with WriteReporting<InstallmentsScreen> {
  Future<void> _issueDue(InstallmentsViewModel viewModel) async {
    final confirmed = await confirmAction(
      context,
      title: 'Émettre les avis échus ?',
      message: 'Les avis des échéances à venir dont la date d’avis est atteinte sont numérotés et figés, 50 au plus par lot. Le locataire est notifié à l’émission.',
      confirmLabel: 'Émettre les avis',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (confirmed && mounted) {
      await report(viewModel.issueDueNotices, 'Émission terminée.');
    }
  }

  Future<void> _pickLease(InstallmentsViewModel viewModel) async {
    final search = LeaseSearchViewModel(
      context.read<RentReadService>(),
      viewModel.organization,
    );
    final lease = await pickLease(context, search);
    search.dispose();
    if (lease == null || !mounted) return;
    await Navigator.pushNamed<Object?>(
      context,
      RentRoutes.lease,
      arguments: ResourceArgs(lease.id),
    );
    if (mounted) await viewModel.load();
  }

  Future<void> _editPeriod(InstallmentsViewModel viewModel) async {
    final period = await pickPeriod(context, (
      from: viewModel.from,
      to: viewModel.to,
    ));
    if (period != null) await viewModel.setPeriod(period.from, period.to);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<InstallmentsViewModel>();
    final display = context.read<ListDisplayController<InstallmentRow>>();
    final access = RentAccess(
      context.watch<MoneyAccessViewModel>().state.dataOrNull,
    );
    final data = viewModel.state.dataOrNull;
    return SubPageScaffold(
      title: 'Appels de loyer',
      fallbackRoute: RouteName.agencyMoneyHome,
      action: access.canOperate
          ? TextButton(
              onPressed: viewModel.busy ? null : () => _issueDue(viewModel),
              child: const Text('Avis échus'),
            )
          : null,
      bottom: UnderlineTabs(
        labels: [for (final filter in InstallmentFilter.values) filter.label],
        selectedIndex: viewModel.filter.index,
        onChanged: (index) => viewModel.select(InstallmentFilter.values[index]),
      ),
      footer: access.canOperate
          ? AppButton(
              label: 'Générer des échéances',
              expanded: true,
              onPressed: viewModel.busy ? null : () => _pickLease(viewModel),
            )
          : null,
      body: DisplayListView<InstallmentRow>(
        controller: display,
        state: viewModel.state.map((data) => data.items),
        onRefresh: viewModel.load,
        emptyMessage: 'Aucune échéance pour ces critères.',
        header: [
          _PeriodRow(viewModel: viewModel, onTap: () => _editPeriod(viewModel)),
          if (writeError case final message?) InlineMessage(message: message),
          if (viewModel.report case final batch?) BatchMessage(report: batch),
          if (data != null && (data.truncated || data.directoryFailed))
            ListNotices(
              truncated: data.truncated,
              directoryFailed: data.directoryFailed,
            ),
        ],
        itemBuilder: (context, row, mode) => installmentTile(
          context,
          row,
          mode,
          () => Navigator.pushNamed<Object?>(
            context,
            RentRoutes.installment,
            arguments: ResourceArgs(row.installment.id),
          ),
        ),
      ),
    );
  }
}

class const _PeriodRow({
  required final InstallmentsViewModel viewModel,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final from = viewModel.from;
    final to = viewModel.to;
    final value = switch ((from, to)) {
      (null, null) => 'Toutes les dates',
      (final f?, null) => 'Dès le ${Formatters.dateLong(f)}',
      (null, final t?) => 'Jusqu’au ${Formatters.dateLong(t)}',
      (final f?, final t?) => Formatters.dateRange(f, t),
    };
    return InfoCard(
      onTap: onTap,
      semanticLabel: 'Modifier la période : $value',
      child: KeyValueRow(label: 'Échéances', value: value),
    );
  }
}
