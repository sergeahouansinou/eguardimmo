import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/tenancy.dart';

class const TenantLeasesTab({
  super.key,
  required final List<TenantLease> leases,
  required final String partyId,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (leases.isEmpty) {
      return Text(
        'Ce locataire n’a aucun bail. Le bail se crée depuis le bien concerné.',
        style: Theme.of(context).textTheme.bodyMedium,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final lease in leases) ...[
          _LeaseCard(lease: lease, partyId: partyId),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}

class const _LeaseCard({
  required final TenantLease lease,
  required final String partyId,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: context.palette.textMuted,
    );
    final line = lease.line;
    final others = [
      for (final party in lease.parties)
        if (party.partyId != partyId && party.isActive) party,
    ];
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(line.reference, style: theme.textTheme.titleSmall),
              ),
              StatusPill(label: line.role.label),
            ],
          ),
          if (line.unitLabel case final unit?) Text(unit, style: muted),
          const SizedBox(height: AppSpacing.sm),
          KeyValueRow(label: 'Situation', value: line.phase.label),
          KeyValueRow(
            label: 'Depuis le',
            value: Formatters.dateLong(line.since),
          ),
          if (line.endDate case final end?)
            KeyValueRow(label: 'Jusqu’au', value: Formatters.dateLong(end)),
          if (lease.balance case final balance?)
            KeyValueRow(label: 'Solde', value: balance.text, emphasized: true),
          if (lease.overdue case final overdue? when !overdue.isZero)
            KeyValueRow(
              label: 'Dont en retard',
              value: overdue.text,
              tone: PillTone.danger,
            ),
          if (others.isNotEmpty) ...[
            const Divider(height: AppSpacing.lg),
            Text('Autres parties du bail', style: theme.textTheme.labelLarge),
            const SizedBox(height: AppSpacing.xs),
            for (final party in others)
              KeyValueRow(label: party.name, value: _role(party)),
          ],
        ],
      ),
    );
  }

  static String _role(LeaseParty party) {
    final guarantee = party.guarantee;
    return switch (party.role) {
      LeaseRole.guarantor =>
        guarantee == null
            ? 'Garant'
            : 'Garant · plafond ${guarantee.limit.text}',
      LeaseRole.tenant =>
        party.jointLiability ? 'Colocataire solidaire' : 'Colocataire',
      LeaseRole.occupant => 'Occupant',
    };
  }
}
