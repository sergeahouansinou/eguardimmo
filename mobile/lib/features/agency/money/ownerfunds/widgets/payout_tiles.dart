import 'package:flutter/material.dart';

import '../../../../../core/display/list_display_options.dart';
import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/compact_row.dart';
import '../../../../../core/widgets/register_row.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../models/owner_funds_enums.dart';
import '../models/payout_batch.dart';
import '../models/payouts_overview.dart';
import '../models/rows.dart';
import 'owner_funds_parts.dart';

class const PayoutLineTile({
  super.key,
  required final PayoutLine line,
  required final DisplayMode mode,
  required final bool selected,
  required final bool canSelect,
  required final ValueChanged<bool> onSelected,
  required final VoidCallback onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final account = line.account;
    final reason = account.exclusionReason;
    final detail =
        '${last4Text(account.bankLast4)} · honoraires dus '
        '${account.feesDue.text}';
    final card = mode == DisplayMode.compact
        ? CompactRow(
            title: line.name,
            subtitle: reason?.label ?? detail,
            trailing: account.net.text,
            onTap: onOpen,
          )
        : RegisterRow(
            title: line.name,
            amount: account.net.text,
            subtitle: detail,
            status: StatusPill(
              label: reason?.label ?? 'Reversible',
              tone: reason == null ? PillTone.success : PillTone.warning,
            ),
            onTap: onOpen,
          );
    if (!canSelect || !account.isReversible) return card;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        card,
        InkWell(
          onTap: () => onSelected(!selected),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Row(
              children: [
                Checkbox(
                  value: selected,
                  visualDensity: VisualDensity.compact,
                  onChanged: (value) => onSelected(value ?? false),
                ),
                const Expanded(child: Text('Inclure dans le lot')),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class const BatchTile({
  super.key,
  required final PayoutBatch batch,
  required final DisplayMode mode,
  required final VoidCallback onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final created = batch.createdAt;
    final subtitle = created == null ? null : 'Créé le ${dayText(created)}';
    if (mode == DisplayMode.compact) {
      return CompactRow(
        title: batch.title,
        subtitle: batch.status.label,
        trailing: subtitle,
        onTap: onOpen,
      );
    }
    return RegisterRow(
      title: batch.title,
      subtitle: subtitle,
      status: StatusPill(label: batch.status.label, tone: batch.status.tone),
      note: batch.secondApproverRequired ? 'Second validateur' : null,
      onTap: onOpen,
    );
  }
}

class const HistoryTile({
  super.key,
  required final PayoutHistoryEntry entry,
  required final DisplayMode mode,
  required final VoidCallback onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final returned = entry.status == ItemStatus.returned;
    final when = entry.executedOn == null
        ? 'Date inconnue'
        : '${returned ? 'Retourné' : 'Versé'} le ${dayText(entry.executedOn)}';
    final lot = entry.batchNumber ?? 'Lot';
    if (mode == DisplayMode.compact) {
      return CompactRow(
        title: entry.mandant.name,
        subtitle: '$lot · $when',
        trailing: entry.net.text,
        trailingColor: returned ? context.palette.onDangerSoft : null,
        onTap: onOpen,
      );
    }
    return RegisterRow(
      title: entry.mandant.name,
      amount: entry.net.text,
      subtitle: '$lot · ${last4Text(entry.bankLast4)}',
      status: StatusPill(label: entry.status.label, tone: entry.status.tone),
      note: when,
      onTap: onOpen,
    );
  }
}

class const SectionGap({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const SizedBox(height: AppSpacing.lg);
}
