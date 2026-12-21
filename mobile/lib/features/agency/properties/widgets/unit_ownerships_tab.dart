import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/action_row.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../shared/lookup_service.dart';
import '../models/ownership.dart';
import '../viewmodels/unit_viewmodel.dart';
import 'ownership_sheets.dart';

class const UnitOwnershipsTab({super.key, required final bool canWrite})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final ownerships = context.watch<OwnershipsViewModel>();
    return RefreshIndicator(
      onRefresh: ownerships.load,
      child: AsyncBody<OwnershipsPage>(
        state: ownerships.state,
        onRetry: ownerships.load,
        isEmpty: (page) => page.rows.isEmpty,
        emptyMessage: 'Aucun propriétaire enregistré pour ce lot.',
        builder: (context, page) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.screenGutter),
          children: [
            if (page.namesNotice case final notice?) ...[
              InlineMessage(message: notice, tone: PillTone.warning),
              const SizedBox(height: AppSpacing.md),
            ],
            for (final (index, row) in page.rows.indexed)
              RuledItem(
                position: RuledPosition.of(index, page.rows.length),
                child: _OwnershipLine(row: row, canWrite: canWrite),
              ),
          ],
        ),
      ),
    );
  }
}

String ownershipPeriod(Ownership ownership) {
  final end = ownership.validTo;
  final start = Formatters.dateLong(ownership.validFrom);
  return end == null
      ? 'Depuis le $start'
      : 'Du $start au ${Formatters.dateLong(end)}';
}

class const _OwnershipLine({
  required final OwnershipRow row,
  required final bool canWrite,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final ownership = row.ownership;
    final theme = Theme.of(context);
    final name = row.partyName ?? 'Contact indisponible';
    final today = DateTime.now();
    final inForce = ownership.isInForceOn(
      DateTime(today.year, today.month, today.day),
    );
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.xs,
        children: [
          Text(name, style: theme.textTheme.labelLarge),
          Text(
            '${ownership.shareText} · ${ownership.nature.label}',
            style: theme.textTheme.bodyMedium,
          ),
          Text(
            ownershipPeriod(ownership),
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.palette.textMuted,
            ),
          ),
          ActionRow(
            alignment: WrapAlignment.start,
            children: [
              StatusPill(
                label: inForce ? 'En cours' : 'Clôturé',
                tone: inForce ? PillTone.success : PillTone.neutral,
              ),
              if (canWrite && ownership.isOpen)
                TextButton(
                  onPressed: () => showEndOwnershipSheet(
                    context,
                    ownerships: context.read<OwnershipsViewModel>(),
                    ownership: ownership,
                    partyName: name,
                  ),
                  child: const Text('Clôturer'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> addOwnership(BuildContext context) => showAddOwnershipSheet(
  context,
  ownerships: context.read<OwnershipsViewModel>(),
  lookup: context.read<LookupService>(),
);
