import 'package:flutter/material.dart';

import '../../../../core/state/load_state.dart';
import '../../../../core/utils/formatters.dart';
import '../../org_ui/ag_badge.dart';
import '../../org_ui/ag_buttons.dart';
import '../../org_ui/ag_icon_chip.dart';
import '../../org_ui/ag_reg.dart';
import '../../org_ui/ag_style.dart';
import '../models/billing_invoice.dart';
import 'subscription_tones.dart';

/// Carte « Factures eGuardImmo » : phrase d'attente pendant l'essai, liste
/// des factures ensuite, panne du prestataire jamais prise pour une liste vide.
class const InvoicesCard({
  super.key,
  required final LoadState<List<BillingInvoice>> state,
  required final String emptyText,
  required final ValueChanged<Uri> onOpen,
  required final VoidCallback onRetry,
}) extends StatelessWidget {
  static const _icon = IconData(0xf639, fontFamily: 'AuthIcons');

  @override
  Widget build(BuildContext context) {
    final invoices = state.dataOrNull;
    return AgCard(
      framed: true,
      gap: 8,
      children: [
        Row(
          spacing: 10,
          children: [
            const AgIconChip(icon: _icon, tone: AgTone.neutral),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Factures eGuardImmo',
                    style: TextStyle(
                      fontSize: 13,
                      height: 18 / 13,
                      fontWeight: FontWeight.w600,
                      color: AgC.text,
                    ),
                  ),
                  if (invoices != null && invoices.isEmpty)
                    Text(emptyText, style: AgText.caption),
                ],
              ),
            ),
          ],
        ),
        if (invoices == null)
          switch (state) {
            Failed<List<BillingInvoice>>(:final message) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AgNote(icon: AgIcons.warning, color: AgC.error, text: message),
                AgTextButton(label: 'Réessayer', onPressed: onRetry),
              ],
            ),
            _ => const AgNote(text: 'Chargement des factures…'),
          }
        else
          for (final invoice in invoices) ...[
            const AgRule(),
            _InvoiceRow(invoice: invoice, onOpen: onOpen),
          ],
      ],
    );
  }
}

class const _InvoiceRow({
  required final BillingInvoice invoice,
  required final ValueChanged<Uri> onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final link = invoice.link;
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        spacing: 10,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(invoice.title, style: AgText.title),
                Text(
                  Formatters.dateLong(invoice.issuedAt.toLocal()),
                  style: AgText.caption,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                Formatters.money(
                  invoice.total.amount,
                  currency: invoice.total.currency,
                ),
                style: AgText.amount,
              ),
              AgBadge(label: invoice.statusLabel, tone: invoice.agTone),
            ],
          ),
        ],
      ),
    );
    if (link == null) return row;
    return Semantics(
      button: true,
      label: 'Ouvrir la facture ${invoice.title}',
      excludeSemantics: true,
      child: InkWell(onTap: () => onOpen(link), child: row),
    );
  }
}
