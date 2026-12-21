import 'package:flutter/material.dart';

import '../../../../../core/display/list_display_options.dart';
import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/compact_row.dart';
import '../../../../../core/widgets/register_row.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../models/account_ledger.dart';
import '../models/accounting_labels.dart';
import '../models/journal_entry.dart';
import '../models/journal_line.dart';
import '../models/ledger_refs.dart';

String lineSubtitle(DateTime date, String journal, String reference) =>
    '${Formatters.dateLong(date)} · ${AccountingLabels.journal(journal)} · $reference';

class const _Pills({
  required final bool debit,
  final MatchRef? match,
  final bool reversal = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.md,
    children: [
      StatusPill(label: debit ? 'Débit' : 'Crédit', tone: PillTone.info),
      if (match != null)
        StatusPill(label: 'Lettrée ${match!.code}', tone: PillTone.success),
      if (reversal)
        const StatusPill(label: 'Contre-passation', tone: PillTone.warning),
    ],
  );
}

class const JournalLineTile({
  super.key,
  required final JournalLine line,
  required final DisplayMode mode,
  final bool selected = false,
  final bool showBalance = false,
  final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final balance = line.balance;
    final tile = mode == DisplayMode.compact
        ? CompactRow(
            title: line.label,
            subtitle:
                '${Formatters.dateLong(line.date)} · ${line.account.code}',
            trailing: line.amount.text,
            onTap: onTap,
          )
        : RegisterRow(
            title: line.label,
            amount: line.amount.text,
            subtitle: lineSubtitle(line.date, line.journal, line.reference),
            status: _Pills(
              debit: line.isDebit,
              match: line.match,
              reversal: line.isReversal,
            ),
            note: showBalance && balance != null
                ? 'Solde ${balance.text}'
                : [line.account.code, ?line.party?.displayName].join(' · '),
            onTap: onTap,
          );
    if (!selected) return tile;
    return ColoredBox(color: context.palette.primarySoft, child: tile);
  }
}

class const LedgerLineTile({
  super.key,
  required final LedgerLine line,
  final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final debit = !line.debit.isZero;
    return RegisterRow(
      title: line.label,
      amount: (debit ? line.debit : line.credit).text,
      subtitle: lineSubtitle(line.date, line.journal, line.reference),
      status: _Pills(debit: debit, match: line.match),
      note: 'Solde ${line.balance.text}',
      onTap: onTap,
    );
  }
}

class const EntryTile({
  super.key,
  required final JournalEntry entry,
  required final DisplayMode mode,
  final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final lines = entry.linesCount;
    final subtitle = lineSubtitle(
      entry.entryDate,
      entry.journal,
      entry.reference,
    );
    if (mode == DisplayMode.compact) {
      return CompactRow(
        title: entry.label,
        subtitle: subtitle,
        trailing: lines == null ? null : '$lines l.',
        onTap: onTap,
      );
    }
    return RegisterRow(
      title: entry.label,
      subtitle: subtitle,
      status: entry.isReversal
          ? const StatusPill(label: 'Contre-passation', tone: PillTone.warning)
          : StatusPill(label: AccountingLabels.source(entry.sourceType)),
      note: lines == null ? null : '$lines ligne${lines > 1 ? 's' : ''}',
      onTap: onTap,
    );
  }
}
