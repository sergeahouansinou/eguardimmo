import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../recovery/widgets/debt_widgets.dart';
import '../models/tenant_summary.dart';
import 'party_avatar.dart';

PillTone stateTone(TenantState state) => switch (state) {
  TenantState.running => PillTone.success,
  TenantState.notice => PillTone.warning,
  TenantState.upcoming => PillTone.info,
  TenantState.ended || TenantState.noLease => PillTone.neutral,
};

class const TenantCard({
  super.key,
  required final TenantSummary tenant,
  final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final muted = theme.textTheme.bodySmall?.copyWith(color: p.textMuted);
    final contact = [?tenant.party.phone, ?tenant.party.email];
    return InfoCard(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PartyAvatar(name: tenant.name),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.xs,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tenant.name,
                        style: theme.textTheme.labelLarge,
                      ),
                    ),
                    if (tenant.inDebt)
                      Text(
                        tenant.debt!.text,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: p.danger,
                        ),
                      ),
                  ],
                ),
                if (tenant.unitLabel case final unit?) Text(unit, style: muted),
                if (contact.isNotEmpty) Text(contact.join(' · '), style: muted),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xxs,
                  children: [
                    StatusPill(
                      label: tenant.state.label,
                      tone: stateTone(tenant.state),
                    ),
                    if (tenant.inDebt && tenant.daysOverdue != null)
                      StatusPill(
                        label: daysLate(tenant.daysOverdue!),
                        tone: lateTone(tenant.daysOverdue),
                      ),
                    if (tenant.isArchived) const StatusPill(label: 'Archivé'),
                  ],
                ),
              ],
            ),
          ),
          if (onTap != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xxs),
              child: Icon(
                Icons.chevron_right_rounded,
                size: AppSpacing.icon,
                color: p.textMuted,
              ),
            ),
        ],
      ),
    );
  }
}
