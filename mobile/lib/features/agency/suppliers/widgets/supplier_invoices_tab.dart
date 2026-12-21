import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/async_list_view.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/register_row.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/supplier_invoice.dart';
import '../services/suppliers_service.dart';
import '../viewmodels/supplier_activity_viewmodels.dart';
import 'supplier_interventions_tab.dart';

PillTone _tone(SupplierInvoiceStatus status) => switch (status) {
  SupplierInvoiceStatus.recorded => PillTone.info,
  SupplierInvoiceStatus.allocated => PillTone.success,
  SupplierInvoiceStatus.cancelled => PillTone.neutral,
};

class const SupplierInvoicesTab({
  super.key,
  required final String organization,
  required final String partyId,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (c) => SupplierInvoicesViewModel(
      c.read<SuppliersService>(),
      organization,
      partyId,
    )..load(),
    child: const _InvoicesList(),
  );
}

class const _InvoicesList() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<SupplierInvoicesViewModel>();
    final result = viewModel.state.dataOrNull;
    return AsyncListView<SupplierInvoice>(
      state: viewModel.state.map((data) => data.invoices),
      onRefresh: viewModel.load,
      emptyMessage: switch (result) {
        null => 'Aucune facture.',
        SupplierInvoices(:final unreadable) when unreadable > 0 =>
          'Aucune facture lue : $unreadable fiche(s) d’intervention n’ont '
              'pas pu être lues. Tirez vers le bas pour réessayer.',
        SupplierInvoices(:final examined) =>
          'Aucune facture dans les $examined intervention(s) examinée(s).',
      },
      header: [
        if (result != null) _Summary(result: result, onRetry: viewModel.load),
      ],
      itemBuilder: (context, invoice) => RegisterRow(
        title: 'Facture ${invoice.number}',
        amount: invoice.total.text,
        subtitle: _subtitle(invoice),
        status: StatusPill(
          label: invoice.status.label,
          tone: _tone(invoice.status),
        ),
        note: invoice.exceedsApproved ? 'Au-delà du montant engagé' : null,
        onTap: () => openIntervention(context, invoice.interventionId),
      ),
    );
  }

  static String _subtitle(SupplierInvoice invoice) {
    final due = invoice.dueOn;
    return [
      invoice.interventionReference,
      Formatters.dateLong(invoice.invoiceOn),
      if (due != null) 'échéance ${Formatters.dateLong(due)}',
    ].join(' · ');
  }
}

class const _Summary({
  required final SupplierInvoices result,
  required final VoidCallback onRetry,
}) extends StatelessWidget {
  static const scanNotice =
      'Les factures sont lues dans les fiches des interventions terminées, '
      'facturées ou clôturées de ce prestataire.';

  @override
  Widget build(BuildContext context) {
    final total = result.totalBilled;
    final theme = Theme.of(context);
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.xs,
        children: [
          Text(
            total == null
                ? 'Total facturé indisponible'
                : 'Total facturé : ${total.text}',
            style: theme.textTheme.titleMedium,
          ),
          Text(scanNotice, style: theme.textTheme.bodySmall),
          if (result.notExamined > 0)
            Text(
              'Seules les ${SuppliersService.invoiceScanLimit} interventions '
              'les plus récentes ont été examinées : ${result.notExamined} de '
              'plus ne sont pas comptées.',
              style: theme.textTheme.bodySmall,
            ),
          if (result.unreadable > 0) ...[
            Text(
              '${result.unreadable} fiche(s) d’intervention n’ont pas pu être '
              'lues : le total peut être incomplet.',
              style: theme.textTheme.bodySmall,
            ),
            TextButton(onPressed: onRetry, child: const Text('Réessayer')),
          ],
        ],
      ),
    );
  }
}
