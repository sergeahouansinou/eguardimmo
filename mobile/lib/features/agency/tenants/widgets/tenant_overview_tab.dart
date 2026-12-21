import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/tenant_detail.dart';
import '../models/tenant_rent.dart';
import 'party_avatar.dart';

class const TenantOverviewTab({
  super.key,
  required final TenantDetail detail,
  required final bool canWrite,
  required final VoidCallback onInvite,
  required final VoidCallback onRevoke,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final profile = detail.profile;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: context.palette.textMuted,
    );
    final address = profile.address;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            PartyAvatar(name: profile.displayName, size: 56),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(profile.displayName, style: theme.textTheme.titleMedium),
                  Wrap(
                    spacing: AppSpacing.sm,
                    children: [
                      StatusPill(label: detail.state.label),
                      if (profile.isArchived)
                        const StatusPill(label: 'Archivé'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        const SectionLabel(title: 'Identité'),
        InfoCard(
          child: Column(
            children: [
              KeyValueRow(label: 'Type', value: profile.kind.label),
              if (profile.birthDate case final birth?)
                KeyValueRow(
                  label: 'Naissance',
                  value: Formatters.dateLong(birth),
                ),
              if (profile.profession case final job? when job.isNotEmpty)
                KeyValueRow(label: 'Profession', value: job),
              for (final identifier in profile.identifiers)
                KeyValueRow(
                  label: identifier.scheme.label,
                  value: identifier.masked,
                ),
              if (profile.categories.isNotEmpty)
                KeyValueRow(
                  label: 'Catégories',
                  value: profile.categories.join(', '),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const SectionLabel(title: 'Coordonnées'),
        InfoCard(
          child: Column(
            children: [
              for (final point in profile.contactPoints)
                KeyValueRow(
                  label: point.label ?? point.type.label,
                  value: point.value,
                ),
              if (address != null)
                KeyValueRow(label: 'Adresse', value: address.oneLine),
              if (profile.contactPoints.isEmpty && address == null)
                Text('Aucune coordonnée renseignée.', style: muted),
            ],
          ),
        ),
        if (profile.bankAccounts.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          const SectionLabel(title: 'Comptes bancaires'),
          InfoCard(
            child: Column(
              children: [
                for (final account in profile.bankAccounts)
                  KeyValueRow(
                    label: account.holderName,
                    value:
                        '•••• ${account.ibanLast4}${account.isActive ? '' : ' (clos)'}',
                  ),
              ],
            ),
          ),
        ],
        if (profile.note case final note? when note.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          const SectionLabel(title: 'Note'),
          InfoCard(child: Text(note, style: theme.textTheme.bodyMedium)),
        ],
        const SizedBox(height: AppSpacing.lg),
        const SectionLabel(title: 'Espace locataire'),
        InfoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              KeyValueRow(label: 'Accès', value: detail.access.status.label),
              if (detail.access.emailHint case final hint?)
                KeyValueRow(label: 'Adresse', value: hint),
              if (detail.access.expiresAt case final expires?)
                KeyValueRow(
                  label: 'Invitation valable jusqu’au',
                  value: Formatters.dateLong(expires),
                ),
              if (canWrite) ...[
                const SizedBox(height: AppSpacing.sm),
                if (detail.access.status == TenantAccessStatus.linked)
                  AppButton(
                    label: 'Révoquer l’accès',
                    style: AppButtonStyle.dangerOutline,
                    onPressed: onRevoke,
                  )
                else
                  AppButton(
                    label: detail.access.status == TenantAccessStatus.invited
                        ? 'Renvoyer l’invitation'
                        : 'Inviter à l’espace locataire',
                    style: AppButtonStyle.outline,
                    onPressed: onInvite,
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
