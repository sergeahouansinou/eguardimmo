import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/routes/route_args.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/ruled_facts.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../money_route_names.dart';
import '../models/rent_receipt.dart';
import '../rent_route_names.dart';
import '../viewmodels/receipt_detail_viewmodel.dart';
import '../widgets/rent_documents.dart';
import '../widgets/rent_text.dart';

class const ReceiptDetailScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ReceiptDetailViewModel>();
    final receipt = viewModel.state.dataOrNull;
    return SubPageScaffold(
      title: 'Quittance',
      fallbackRoute: MoneyRoutes.receipts,
      footer: receipt == null || receipt.isVoid
          ? null
          : AppButton(
              label: 'Aperçu et partage du PDF',
              expanded: true,
              onPressed: () => openReceipt(
                context,
                organization: viewModel.organization,
                receiptId: receipt.id,
                number: receipt.number,
              ),
            ),
      body: AsyncBody<RentReceipt>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, receipt) => RefreshIndicator(
          onRefresh: viewModel.load,
          child: _Content(receipt: receipt),
        ),
      ),
    );
  }
}

class const _Content({required final RentReceipt receipt})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final period = receipt.periodStart == null || receipt.periodEnd == null
        ? null
        : RentText.period(receipt.periodStart!, receipt.periodEnd!);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      children: [
        Text(
          receipt.tenantLabel,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.xs),
        StatusPill(
          label: receipt.isVoid ? 'Annulée' : 'Valide',
          tone: receipt.isVoid ? PillTone.neutral : PillTone.success,
        ),
        if (receipt.isVoid) ...[
          const SizedBox(height: AppSpacing.md),
          InlineMessage(
            message:
                'Cette quittance est nulle${receipt.voidReason == null ? '' : ' : ${receipt.voidReason}'}. Son PDF n’est plus délivré.',
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        const SectionLabel(title: 'Quittance'),
        RuledFacts(
          children: [
            KeyValueRow(label: 'Numéro', value: receipt.number),
            KeyValueRow(
              label: 'Émise le',
              value: Formatters.dateLong(receipt.issuedOn),
            ),
            if (period != null) KeyValueRow(label: 'Période', value: period),
            if (receipt.unitLabel case final unit?)
              KeyValueRow(label: 'Bien', value: unit),
            KeyValueRow(label: 'Bail', value: receipt.leaseReference ?? '—'),
          ],
        ),
        const SizedBox(height: AppSpacing.section),
        const SectionLabel(title: 'Montants'),
        RuledFacts(
          children: [
            KeyValueRow(label: 'Loyer hors charges', value: receipt.rent.text),
            KeyValueRow(label: 'Charges', value: receipt.charges.text),
            if (!receipt.vat.isZero)
              KeyValueRow(label: 'TVA', value: receipt.vat.text),
            KeyValueRow(
              label: 'Total',
              value: receipt.total.text,
              emphasized: true,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.section),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => Navigator.pushNamed<Object?>(
              context,
              RentRoutes.installment,
              arguments: ResourceArgs(receipt.installmentId),
            ),
            child: const Text('Voir l’échéance'),
          ),
        ),
      ],
    );
  }
}
