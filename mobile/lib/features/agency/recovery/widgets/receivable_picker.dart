import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../models/debtor_account.dart';
import '../services/recovery_service.dart';

String receivableTitle(Receivable receivable) {
  final period = receivable.periodStart == null || receivable.periodEnd == null
      ? null
      : Formatters.dateRange(receivable.periodStart!, receivable.periodEnd!);
  return receivable.isInvoice
      ? 'Facture ${receivable.reference ?? ''}'.trim()
      : 'Loyer ${period ?? Formatters.dateLong(receivable.dueDate)}';
}

ReceivableSelection selectionOf(
  List<Receivable> receivables,
  Set<String> chosen,
) => ReceivableSelection(
  installmentIds: [
    for (final r in receivables)
      if (chosen.contains(r.itemId) && !r.isInvoice) r.itemId,
  ],
  invoiceIds: [
    for (final r in receivables)
      if (chosen.contains(r.itemId) && r.isInvoice) r.itemId,
  ],
);

/// Cases à cocher des créances d'un bail : montant restant dû et retard.
class const ReceivableChecklist({
  super.key,
  required final List<Receivable> receivables,
  required final Set<String> chosen,
  required final ValueChanged<Set<String>> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: context.palette.textMuted,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final receivable in receivables)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: chosen.contains(receivable.itemId),
            onChanged: (checked) => onChanged({
              for (final id in chosen)
                if (id != receivable.itemId) id,
              if (checked ?? false) receivable.itemId,
            }),
            title: Text(receivableTitle(receivable)),
            subtitle: Text(
              'Échéance ${Formatters.dateLong(receivable.dueDate)} · reste ${receivable.outstanding.text}',
              style: muted,
            ),
          ),
      ],
    );
  }
}

class const AddItemsSheet({
  super.key,
  required final List<Receivable> receivables,
}) extends StatefulWidget {
  @override
  State<AddItemsSheet> createState() => _AddItemsSheetState();
}

class _AddItemsSheetState() extends State<AddItemsSheet> {
  Set<String> _chosen = {};

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = widget.receivables
        .where((r) => _chosen.contains(r.itemId))
        .fold<int>(0, (sum, r) => sum + r.outstanding.minor);
    final currency = widget.receivables.firstOrNull?.outstanding.currency;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Ajouter des créances', style: theme.textTheme.titleLarge),
        const SizedBox(height: AppSpacing.md),
        if (widget.receivables.isEmpty)
          Text(
            'Aucune autre créance impayée sur ce bail.',
            style: theme.textTheme.bodyMedium,
          )
        else
          ReceivableChecklist(
            receivables: widget.receivables,
            chosen: _chosen,
            onChanged: (chosen) => setState(() => _chosen = chosen),
          ),
        if (currency != null && _chosen.isNotEmpty)
          KeyValueRow(
            label: 'Reste dû ajouté',
            value: Formatters.money(total, currency: currency),
            emphasized: true,
          ),
        const SizedBox(height: AppSpacing.md),
        AppButton(
          label: 'Ajouter au dossier',
          expanded: true,
          onPressed: _chosen.isEmpty
              ? null
              : () =>
                    Navigator.of(context)
                        .pop(selectionOf(widget.receivables, _chosen)),
        ),
      ],
    );
  }
}
