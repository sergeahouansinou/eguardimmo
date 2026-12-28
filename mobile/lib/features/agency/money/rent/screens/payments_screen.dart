import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_icon_button.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../../core/widgets/write_reporting.dart';
import '../../viewmodels/money_access_viewmodel.dart';
import '../models/payment_query.dart';
import '../models/rent_access.dart';
import '../rent_route_names.dart';
import '../viewmodels/payments_viewmodel.dart';
import '../widgets/batch_message.dart';
import '../widgets/payment_card.dart';
import '../widgets/payment_filter_sheet.dart';
import '../widgets/reg/reg_controls.dart';
import '../widgets/reg/reg_parts.dart';
import '../widgets/reg/reg_sheets.dart';
import '../widgets/reg/reg_style.dart';
import '../widgets/rent_navigation.dart';

class const PaymentsScreen({super.key}) extends StatefulWidget {
  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState()
    extends State<PaymentsScreen>
    with WriteReporting<PaymentsScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _filters(PaymentsViewModel viewModel) async {
    final next = await showPaymentFilters(context, viewModel.filters);
    if (next != null) await viewModel.applyFilters(next);
  }

  Future<void> _cancel(PaymentsViewModel viewModel, PaymentListRow row) async {
    final payment = row.row.payment;
    final reason = await askCancellationReason(
      context,
      title: 'Annuler le paiement',
      message:
          'Annuler le paiement ${payment.reference ?? 'sans référence'} de ${payment.amount.text} ? L’écriture est contrepassée, rien n’est supprimé ; une quittance devenue fausse est déclarée nulle.',
      placeholder: 'Ex. chèque impayé, erreur de saisie…',
    );
    if (reason == null || !mounted) return;
    final done = await report(
      () => viewModel.cancel(payment, reason),
      'Paiement annulé',
    );
    if (done && mounted) showRentToast(context, 'Paiement annulé');
  }

  void _installment(PaymentListRow row) {
    final id = row.installmentId;
    if (id != null) {
      RentNavigation.detail(context, id);
    } else {
      Navigator.pushNamed<Object?>(
        context,
        RentRoutes.payment,
        arguments: ResourceArgs(row.row.payment.id),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PaymentsViewModel>();
    final access = RentAccess(
      context.watch<MoneyAccessViewModel>().state.dataOrNull,
    );
    final manual = viewModel.tab == PaymentsTab.manual;
    return SubPageScaffold(
      title: 'Paiements',
      fallbackRoute: RouteName.agencyMoneyHome,
      action: manual
          ? access.canRecord
                ? AppIconButton(
                    icon: Icons.add_rounded,
                    tooltip: 'Nouveau paiement',
                    onPressed: () async {
                      await Navigator.pushNamed<Object?>(
                        context,
                        RentRoutes.newPayment,
                      );
                      if (mounted) await viewModel.load();
                    },
                  )
                : null
          : StatusSelect<OnlineFilter>(
              options: [
                for (final f in OnlineFilter.values) (label: f.label, value: f),
              ],
              selected: viewModel.onlineFilter,
              onChanged: viewModel.selectOnline,
            ),
      bottom: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EqualTabs(
            labels: [for (final tab in PaymentsTab.values) tab.label],
            selected: viewModel.tab.index,
            onChanged: (i) => viewModel.selectTab(PaymentsTab.values[i]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 12, 10, 0),
            child: Row(
              spacing: 8,
              children: [
                Expanded(
                  child: RegSearchField(
                    controller: _search,
                    hint: 'Référence, locataire ou bien…',
                    label: 'Rechercher un paiement',
                    onChanged: viewModel.setQuery,
                  ),
                ),
                if (manual)
                  FilterButton(
                    active: viewModel.filters.active,
                    onPressed: () => _filters(viewModel),
                  ),
              ],
            ),
          ),
        ],
      ),
      body: AsyncBody<PaymentsData>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, data) {
          final rows = viewModel.visibleManual;
          final online = viewModel.visibleOnline;
          final count = manual ? rows.length : online.length;
          final sum = manual ? viewModel.manualSum : viewModel.onlineSum;
          return RefreshIndicator(
            onRefresh: viewModel.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(10, 12, 10, 24),
              children: [
                if (writeError case final message?) ...[
                  const SizedBox(height: AppSpacing.sm),
                  InlineMessage(message: message),
                ],
                if (data.truncated || data.directoryFailed) ...[
                  const SizedBox(height: AppSpacing.sm),
                  ListNotices(
                    truncated: data.truncated,
                    directoryFailed: data.directoryFailed,
                  ),
                ],
                if (count > 0) ...[
                  const SizedBox(height: 10),
                  SummaryRow(
                    count: count,
                    label: manual ? 'Total encaissé' : 'Encaissé en ligne',
                    amount: sum?.total.text ?? '—',
                  ),
                ],
                const SizedBox(height: 10),
                if (count == 0)
                  const RegEmpty(
                    icon: RentIcons.emptyPayments,
                    title: 'Aucun paiement trouvé',
                    message: 'Modifiez votre recherche ou vos filtres.',
                  )
                else if (manual)
                  RegList(
                    children: [
                      for (final row in rows)
                        ManualPaymentCard(
                          key: ValueKey(row.row.payment.id),
                          row: row,
                          canCancel: access.canRecord,
                          onInstallment: () => _installment(row),
                          onCancel: () => _cancel(viewModel, row),
                        ),
                    ],
                  )
                else
                  RegList(
                    children: [
                      for (final row in online)
                        OnlinePaymentCard(key: ValueKey(row.id), row: row),
                    ],
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
