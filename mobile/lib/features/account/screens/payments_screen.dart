import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/services/app_clock.dart';
import '../../../core/widgets/planche/planche.dart';
import '../../tenant/models/online_payment.dart';
import '../models/payment_history.dart';
import '../utils/money_totals.dart';
import '../viewmodels/payment_history_viewmodel.dart';
import '../widgets/account_scroll.dart';
import '../widgets/history/payment_detail_sheet.dart';
import '../widgets/history/payment_row.dart';
import '../widgets/planche_session_gate.dart';

/// Maquette 49 : « Mes paiements ».
class const PaymentsScreen({super.key}) extends StatelessWidget {
  static const title = 'Mes paiements';

  @override
  Widget build(BuildContext context) {
    return PlancheSessionGate(
      title: title,
      signedOutMessage: 'Connectez-vous pour voir vos paiements.',
      builder: (context, _) => const _PaymentsView(),
    );
  }
}

class const _PaymentsView() extends StatefulWidget {
  @override
  State<_PaymentsView> createState() => _PaymentsViewState();
}

class _PaymentsViewState() extends State<_PaymentsView> {
  PaymentFilter _filter = PaymentFilter.all;

  Future<void> _cancel(
    PaymentHistoryViewModel viewModel,
    OnlinePayment payment,
  ) async {
    final outcome = await viewModel.cancel(payment);
    if (!mounted) return;
    final error = outcome.error;
    showPlancheToast(
      context,
      error ?? 'Paiement annulé',
      warning: error != null,
    );
  }

  void _open(PaymentHistoryViewModel viewModel, PaymentEntry entry) {
    showPaymentDetail(
      context,
      entry: entry,
      onCancel: () => _cancel(viewModel, entry.payment),
      onReceipt: () {
        if (mounted) {
          Navigator.pushNamed<Object?>(context, RouteName.tenantDocuments);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PaymentHistoryViewModel>();
    final year = context.read<AppClock>().now().year;
    return PlancheScaffold(
      title: PaymentsScreen.title,
      body: PlancheLoadBody<PaymentHistory>(
        state: viewModel.state,
        onRetry: viewModel.load,
        isEmpty: (history) => history.entries.isEmpty,
        emptyBuilder: (_) => const PlancheEmpty(
          icon: PlancheIcons.creditcard,
          title: 'Aucun paiement',
          message: 'Vos paiements en ligne apparaîtront ici.',
        ),
        builder: (context, history) {
          final items = history.filtered(_filter);
          final currency = history.currency ?? 'EUR';
          return AccountScroll(
            onRefresh: viewModel.load,
            children: [
              PlancheKpiGroup(
                items: [
                  PlancheKpi(
                    label: 'Payé en $year',
                    value: MoneyTotals.text(
                      history.paidIn(year),
                      fallbackCurrency: currency,
                    ),
                    tone: PlancheTone.ok,
                  ),
                  PlancheKpi(
                    label: 'En cours',
                    value: MoneyTotals.text(
                      history.inProgress,
                      fallbackCurrency: currency,
                    ),
                  ),
                ],
              ),
              PlancheSectionHeader(
                title: 'Paiements',
                action: PlancheStatusFilter<PaymentFilter>(
                  label: 'Filtrer par statut',
                  selected: _filter,
                  onSelected: (value) => setState(() => _filter = value),
                  options: [
                    for (final filter in PaymentFilter.values)
                      PlancheStatusOption(value: filter, label: filter.label),
                  ],
                ),
              ),
              if (items.isEmpty)
                const PlancheEmpty(
                  icon: PlancheIcons.creditcard,
                  title: 'Aucun paiement',
                  message: 'Aucun paiement ne correspond à ce filtre.',
                )
              else
                PlancheList(
                  children: [
                    for (final entry in items)
                      PaymentRow(
                        entry: entry,
                        onTap: () => _open(viewModel, entry),
                      ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}
