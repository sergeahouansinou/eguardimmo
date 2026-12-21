import 'package:flutter/material.dart';

import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../models/account_ledger.dart';
import 'line_tiles.dart';

sealed class const _Row() {}

final class const _Header(final LedgerGroup group, final bool single)
    extends _Row;

final class const _Line(final LedgerLine line, final int index, final int count)
    extends _Row;

final class const _Footer(final LedgerGroup group) extends _Row;

/// Relevé du compte : un bloc par tiers (ouverture, lignes, totaux), chaque
/// ligne ouvre son écriture. Construit à la demande, jamais en une colonne.
class const LedgerStatement({
  super.key,
  required final AccountLedger ledger,
  required final void Function(LedgerLine line) onOpenLine,
}) extends StatelessWidget {
  List<_Row> get _rows {
    final single =
        ledger.groups.length == 1 && ledger.groups.first.party == null;
    return [
      for (final group in ledger.groups) ...[
        _Header(group, single),
        for (var i = 0; i < group.lines.length; i++)
          _Line(group.lines[i], i, group.lines.length),
        _Footer(group),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    return SliverList.builder(
      itemCount: rows.length,
      itemBuilder: (context, index) => switch (rows[index]) {
        _Header(:final group, :final single) =>
          single ? const SizedBox.shrink() : _GroupHeader(group: group),
        _Line(:final line, :final index, :final count) => RuledItem(
          position: RuledPosition.of(index, count),
          child: LedgerLineTile(line: line, onTap: () => onOpenLine(line)),
        ),
        _Footer(:final group) => _GroupFooter(group: group),
      },
    );
  }
}

class const _GroupHeader({required final LedgerGroup group})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(group.title, style: theme.textTheme.titleMedium),
          Text(
            'Solde d’ouverture ${group.opening.text}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.palette.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class const _GroupFooter({required final LedgerGroup group})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.sm),
    child: InfoCard(
      child: Column(
        children: [
          KeyValueRow(label: 'Débit', value: group.debit.text),
          KeyValueRow(label: 'Crédit', value: group.credit.text),
          KeyValueRow(
            label: 'Solde de clôture',
            value: group.closing.text,
            emphasized: true,
          ),
        ],
      ),
    ),
  );
}
