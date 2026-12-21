import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/routes/route_args.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/register_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/ruled_facts.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../../core/widgets/write_reporting.dart';
import '../../money_route_names.dart';
import '../../viewmodels/money_access_viewmodel.dart';
import '../models/payment_detail.dart';
import '../models/rent_access.dart';
import '../rent_route_names.dart';
import '../viewmodels/payment_detail_viewmodel.dart';
import '../widgets/reason_sheet.dart';
import '../widgets/rent_text.dart';

class const PaymentDetailScreen({super.key}) extends StatefulWidget {
  @override
  State<PaymentDetailScreen> createState() => _PaymentDetailScreenState();
}

class _PaymentDetailScreenState()
    extends State<PaymentDetailScreen>
    with WriteReporting<PaymentDetailScreen> {
  Future<void> _cancel(PaymentDetailViewModel viewModel) async {
    final reason = await askReason(
      context,
      title: 'Annuler ce paiement ?',
      message: 'L’écriture est contrepassée et le reste dû des échéances est recalculé ; rien n’est supprimé. Une quittance devenue fausse est déclarée nulle.',
      placeholder: 'Ex. Chèque rejeté par la banque',
      submitLabel: 'Annuler le paiement',
    );
    if (reason != null && mounted) {
      await report(() => viewModel.cancel(reason), 'Paiement annulé.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PaymentDetailViewModel>();
    final access = RentAccess(
      context.watch<MoneyAccessViewModel>().state.dataOrNull,
    );
    final detail = viewModel.state.dataOrNull;
    final canCancel =
        detail != null && detail.payment.canCancel && access.canOperate;
    return SubPageScaffold(
      title: 'Paiement',
      fallbackRoute: MoneyRoutes.payments,
      footer: canCancel
          ? AppButton(
              label: 'Annuler le paiement',
              style: AppButtonStyle.dangerOutline,
              expanded: true,
              loading: viewModel.busy,
              onPressed: () => _cancel(viewModel),
            )
          : null,
      body: AsyncBody<PaymentDetail>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, detail) => RefreshIndicator(
          onRefresh: viewModel.load,
          child: _Content(detail: detail, writeError: writeError),
        ),
      ),
    );
  }
}

class const _Content({
  required final PaymentDetail detail,
  required final String? writeError,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final payment = detail.payment;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      children: [
        if (writeError case final message?) ...[
          InlineMessage(message: message),
          const SizedBox(height: AppSpacing.md),
        ],
        Text(
          detail.lease?.tenantLabel ?? 'Locataire',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.xs),
        StatusPill(label: payment.status.label, tone: payment.status.tone),
        const SizedBox(height: AppSpacing.xl),
        const SectionLabel(title: 'Paiement'),
        RuledFacts(
          children: [
            KeyValueRow(
              label: 'Montant',
              value: payment.amount.text,
              emphasized: true,
            ),
            KeyValueRow(label: 'Moyen', value: payment.method.label),
            KeyValueRow(
              label: 'Reçu le',
              value: Formatters.dateLong(payment.receivedOn),
            ),
            KeyValueRow(
              label: 'Référence',
              value: payment.reference ?? 'Sans référence',
            ),
            if (payment.note case final note?)
              KeyValueRow(label: 'Note', value: note),
            if (payment.recordedAt case final at?)
              KeyValueRow(
                label: 'Enregistré le',
                value: Formatters.dateTime(at.toLocal()),
              ),
            if (payment.advance case final advance? when !advance.isZero)
              KeyValueRow(label: 'Conservé en avance', value: advance.text),
            if (payment.cancelledOn case final day?)
              KeyValueRow(
                label: 'Annulé le',
                value: Formatters.dateLong(day),
                tone: PillTone.danger,
              ),
            if (payment.cancellationReason case final reason?)
              KeyValueRow(label: 'Motif', value: reason),
            KeyValueRow(label: 'Bail', value: detail.lease?.reference ?? '—'),
          ],
        ),
        const SizedBox(height: AppSpacing.section),
        const SectionLabel(title: 'Imputation sur les échéances'),
        if (payment.allocations.isEmpty)
          Text(
            payment.isCancelled
                ? 'Les imputations de ce paiement ont été contrepassées.'
                : 'Aucune échéance n’est imputée : le montant est conservé en avance sur le bail.',
            style: Theme.of(context).textTheme.bodyMedium,
          )
        else
          RuledGroup(
            children: [
              for (final allocation in payment.allocations)
                RegisterRow(
                  title: _label(detail, allocation.installmentId),
                  amount: allocation.amount.text,
                  subtitle: detail
                      .installments[allocation.installmentId]
                      ?.status
                      .label,
                  onTap: () => Navigator.pushNamed<Object?>(
                    context,
                    RentRoutes.installment,
                    arguments: ResourceArgs(allocation.installmentId),
                  ),
                ),
            ],
          ),
      ],
    );
  }

  String _label(PaymentDetail detail, String installmentId) {
    final installment = detail.installments[installmentId];
    return installment == null
        ? 'Échéance'
        : RentText.period(installment.periodStart, installment.periodEnd);
  }
}
