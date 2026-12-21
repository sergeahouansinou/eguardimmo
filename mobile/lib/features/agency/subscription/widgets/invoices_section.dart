import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/async_section.dart';
import '../../../../core/widgets/register_row.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/billing_invoice.dart';
import '../viewmodels/invoices_viewmodel.dart';

class const InvoicesSection({
  super.key,
  required final void Function(Uri link) onOpen,
}) extends StatefulWidget {
  @override
  State<InvoicesSection> createState() => _InvoicesSectionState();
}

class _InvoicesSectionState() extends State<InvoicesSection> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<InvoicesViewModel>().load().ignore();
    });
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<InvoicesViewModel>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AsyncSection<List<BillingInvoice>>(
          title: 'Factures',
          state: viewModel.state,
          onRetry: viewModel.load,
          isEmpty: (items) => items.isEmpty,
          emptyMessage: 'Aucune facture pour le moment.',
          builder: (context, invoices) => RuledColumn(
            children: [
              for (final invoice in invoices)
                RegisterRow(
                  title: invoice.title,
                  amount: Formatters.money(
                    invoice.total.amount,
                    currency: invoice.total.currency,
                  ),
                  subtitle: Formatters.dateLong(invoice.issuedAt.toLocal()),
                  status: StatusPill(
                    label: invoice.statusLabel,
                    tone: invoice.statusTone,
                  ),
                  note: invoice.link == null ? null : 'Ouvrir',
                  onTap: switch (invoice.link) {
                    final link? => () => widget.onOpen(link),
                    null => null,
                  },
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.section),
      ],
    );
  }
}
