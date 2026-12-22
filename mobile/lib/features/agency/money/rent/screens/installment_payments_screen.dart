import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/models/money.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../../core/widgets/write_reporting.dart';
import '../../money_route_names.dart';
import '../../viewmodels/money_access_viewmodel.dart';
import '../models/installment_payments.dart';
import '../models/payment_query.dart';
import '../models/rent_access.dart';
import '../models/rent_payment.dart';
import '../viewmodels/installment_payments_viewmodel.dart';
import '../widgets/batch_message.dart';
import '../widgets/payment_card.dart';
import '../widgets/payment_filter_sheet.dart';
import '../widgets/reg/dock_bar.dart';
import '../widgets/reg/reg_controls.dart';
import '../widgets/reg/reg_parts.dart';
import '../widgets/reg/reg_sheets.dart';
import '../widgets/reg/reg_style.dart';
import '../widgets/reg/rent_status.dart';
import '../widgets/rent_navigation.dart';
import '../widgets/rent_text.dart';

class const InstallmentPaymentsScreen({super.key}) extends StatefulWidget {
  @override
  State<InstallmentPaymentsScreen> createState() =>
      _InstallmentPaymentsScreenState();
}

class _InstallmentPaymentsScreenState()
    extends State<InstallmentPaymentsScreen>
    with WriteReporting<InstallmentPaymentsScreen> {
  Future<void> _filters(InstallmentPaymentsViewModel viewModel) async {
    final next = await showPaymentFilters(
      context,
      viewModel.filters,
      withTenant: false,
    );
    if (next != null) viewModel.applyFilters(next);
  }

  Future<void> _cancel(
    InstallmentPaymentsViewModel viewModel,
    RentPayment payment,
  ) async {
    final reason = await askCancellationReason(
      context,
      title: 'Annuler le paiement',
      message:
          'Annuler le paiement ${payment.reference ?? 'sans référence'} de ${payment.amount.text} ? L’écriture est contrepassée et le reste dû de l’échéance est recalculé ; rien n’est supprimé.',
      placeholder: 'Ex. chèque impayé, erreur de saisie…',
    );
    if (reason == null || !mounted) return;
    final done = await report(
      () => viewModel.cancel(payment.id, reason),
      'Paiement annulé',
    );
    if (done && mounted) showRentToast(context, 'Paiement annulé');
  }

  Future<void> _record(
    InstallmentPaymentsViewModel viewModel,
    InstallmentPayments data,
  ) async {
    await RentNavigation.record(context, data.installment);
    if (mounted) await viewModel.load();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<InstallmentPaymentsViewModel>();
    final access = RentAccess(
      context.watch<MoneyAccessViewModel>().state.dataOrNull,
    );
    final data = viewModel.state.dataOrNull;
    return SubPageScaffold(
      title: 'Paiements',
      fallbackRoute: MoneyRoutes.installments,
      action: FilterButton(
        active: viewModel.filters.active,
        onPressed: () => _filters(viewModel),
      ),
      footer:
          data == null ||
              !data.installment.canRecordPayment ||
              !access.canRecord
          ? null
          : DockBar(
              primary: DockAction(
                label: 'Enregistrer un paiement',
                icon: RentIcons.addPayment,
                onPressed: () => _record(viewModel, data),
              ),
            ),
      body: AsyncBody<InstallmentPayments>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, data) {
          final rows = viewModel.visible;
          return RefreshIndicator(
            onRefresh: viewModel.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(10, 12, 10, 24),
              children: [
                _Summary(data: data),
                if (writeError case final message?) ...[
                  const SizedBox(height: 8),
                  InlineMessage(message: message),
                ],
                if (data.truncated)
                  const ListNotices(truncated: true, directoryFailed: false),
                if (viewModel.filters.active > 0)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: RegButton(
                      label: 'Initialiser le filtre',
                      icon: RentIcons.reset,
                      kind: RegButtonKind.text,
                      onPressed: () =>
                          viewModel.applyFilters(PaymentFilters.defaults),
                    ),
                  ),
                RegSection(title: 'Historique · ${rows.length}'),
                const SizedBox(height: 6),
                if (rows.isEmpty)
                  const RegEmpty(
                    icon: RentIcons.emptyPayments,
                    title: 'Aucun paiement trouvé',
                    message: 'Modifiez ou initialisez le filtre.',
                  )
                else
                  RegList(
                    children: [
                      for (final payment in rows)
                        HistoryPaymentCard(
                          key: ValueKey(payment.id),
                          payment: payment,
                          canCancel: access.canRecord,
                          onCancel: () => _cancel(viewModel, payment),
                        ),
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

class const _Summary({required final InstallmentPayments data})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final item = data.installment;
    final paid = item.paidAmount;
    return RegList(
      children: [
        RegCard(
          children: [
            LayoutBuilder(
              builder: (context, box) => Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          RentText.period(item.periodStart, item.periodEnd),
                          style: RegText.strong(context),
                        ),
                        Text(
                          '${Formatters.dateRange(item.periodStart, item.periodEnd)} · échéance ${Formatters.dateLong(item.dueDate)}',
                          style: RegText.tertiary(context),
                        ),
                      ],
                    ),
                  ),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: box.maxWidth * .45),
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 6,
                      children: [
                        BadgeText(
                          label: item.status.label,
                          tone: item.status.regTone,
                        ),
                        if (item.isOverdue)
                          const BadgeText(
                            label: 'En retard',
                            tone: RegTone.danger,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Kvr(
              label: 'Réf.',
              value: item.receipt?.number ?? item.notice?.number ?? '—',
            ),
            Kvr(label: 'Locataire', value: data.tenant),
            Kvr(label: 'Loyer (hors charges)', value: item.rent.text),
            Kvr(label: 'Provision pour charges', value: item.charges.text),
            const RegRule(),
            TotalLine(label: 'Total', amount: item.total.text),
            ProgressLine(percent: data.percent),
            Kvr(
              label: 'Total payé',
              value: (paid ?? Money(0, item.total.currency)).text,
              tone: RegTone.success,
            ),
            Kvr(
              label: 'Reste à payer',
              value: (item.outstanding ?? item.total).text,
              tone: RegTone.danger,
            ),
          ],
        ),
      ],
    );
  }
}
