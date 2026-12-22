import 'package:flutter/material.dart';

import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_icon_button.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../display/ledger_format.dart';
import '../models/accounting_labels.dart';
import '../models/ledger_row.dart';

/// Détail d'une écriture du grand livre. Renvoie `true` quand la référence
/// a été copiée : l'écran annonce la copie.
Future<bool?> showLedgerLineSheet(
  BuildContext context, {
  required LedgerRow row,
  required Future<void> Function(String reference) onCopy,
}) => showAppSheet<bool>(
  context,
  builder: (_) => _LineDetail(row: row, onCopy: onCopy),
);

class const _LineDetail({
  required final LedgerRow row,
  required final Future<void> Function(String reference) onCopy,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final line = row.line;
    final debit = row.isDebit;
    final negative = line.balance.minor < 0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            StatusPill(label: row.kind.label, tone: row.kind.tone),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  'Détail de l’écriture',
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ),
            AppIconButton(
              icon: Icons.close_rounded,
              tooltip: 'Fermer',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Block(
              label: debit ? 'Débit' : 'Crédit',
              value: row.amount.text,
              color: debit ? p.onDangerSoft : p.onSuccessSoft,
              background: debit ? p.dangerSoft : p.primarySoft,
            ),
            const SizedBox(width: AppSpacing.sm),
            _Block(
              label: 'Solde',
              value: line.balance.text,
              color: negative ? p.onDangerSoft : p.onSuccessSoft,
              background: negative ? p.dangerSoft : p.primarySoft,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        _Detail(label: row.whoLabel, value: row.who, first: true),
        _Detail(label: 'Libellé', value: line.label),
        _Detail(label: 'Date', value: ledgerDay(line.date)),
        _Detail(
          label: 'Référence',
          value: line.reference,
          trailing: AppIconButton(
            icon: Icons.copy_rounded,
            tooltip: 'Copier la référence',
            onPressed: () async {
              await onCopy(line.reference);
              if (context.mounted) Navigator.of(context).pop(true);
            },
          ),
        ),
        _Detail(
          label: 'Journal',
          value: AccountingLabels.journal(line.journal),
        ),
        _Detail(label: 'Origine', value: row.kind.origin),
        _Detail(label: 'Compte', value: row.account.title),
      ],
    );
  }
}

class const _Block({
  required final String label,
  required final String value,
  required final Color color,
  required final Color background,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: background,
          border: Border.all(color: context.palette.border),
          borderRadius: BorderRadius.circular(AppSpacing.md),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: context.palette.textMuted,
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    maxLines: 1,
                    style: theme.textTheme.titleMedium?.copyWith(color: color),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class const _Detail({
  required final String label,
  required final String value,
  final Widget? trailing,
  final bool first = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final name = Text(
      label,
      style: theme.textTheme.bodySmall?.copyWith(color: p.textMuted),
    );
    final content = Text(value, style: theme.textTheme.labelLarge);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: first ? null : Border(top: BorderSide(color: p.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: MergeSemantics(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (stacked)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [name, content],
                  ),
                )
              else ...[
                SizedBox(width: 92, child: name),
                Expanded(child: content),
              ],
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}
