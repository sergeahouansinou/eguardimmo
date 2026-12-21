import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_icon_button.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/section_card.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/campaign.dart';
import '../models/campaign_rules.dart';
import 'campaign_status_pill.dart';

class const CampaignSummary({super.key, required final Campaign campaign})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xs,
      children: [
        Semantics(
          header: true,
          child: Text(campaign.subject, style: theme.textTheme.titleLarge),
        ),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xxs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            CampaignStatusPill(status: campaign.status),
            Text(
              campaignDateNote(campaign),
              style: theme.textTheme.labelMedium,
            ),
          ],
        ),
      ],
    );
  }
}

class const CampaignMessageSection({
  super.key,
  required final Campaign campaign,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final body = campaign.body;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Message'),
        if (campaign.contentPurged)
          const InlineMessage(
            tone: PillTone.info,
            message: 'Le contenu de cette diffusion a été supprimé à l’issue de sa durée de conservation.',
          )
        else
          RuledItem(
            position: RuledPosition.only,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(
                body == null || body.isEmpty ? 'Aucun message saisi.' : body,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: body == null || body.isEmpty
                      ? context.palette.textMuted
                      : null,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class const CampaignAudienceSection({
  super.key,
  required final Campaign campaign,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheduled = campaign.scheduledAt;
    return SectionCard(
      title: 'Destinataires',
      children: [
        KeyValueRow(label: 'Audience', value: campaign.audienceLabel),
        if (campaign.audience == CampaignAudience.tenants)
          KeyValueRow(
            label: 'Immeubles',
            value: campaign.buildingNames.isEmpty
                ? 'Tous les immeubles'
                : campaign.buildingNames.join(', '),
          ),
        if (scheduled != null && campaign.status == CampaignStatus.scheduled)
          KeyValueRow(
            label: 'Envoi programmé',
            value: Formatters.dateTime(scheduled.toLocal()),
          ),
        KeyValueRow(
          label: 'Annonce dans l’application',
          value: campaign.copyToHistory || campaign.attachments.isNotEmpty
              ? 'Oui'
              : 'Non',
        ),
      ],
    );
  }
}

class const CampaignResultsSection({
  super.key,
  required final Campaign campaign,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final metrics = campaign.metrics;
    final readRate = metrics.sent == 0
        ? ''
        : ' (${(metrics.read * 100 / metrics.sent).round()} %)';
    return SectionCard(
      title: 'Résultats',
      children: [
        KeyValueRow(
          label: 'Destinataires',
          value: '${campaign.recipientCount}',
        ),
        KeyValueRow(label: 'E-mails envoyés', value: '${metrics.sent}'),
        KeyValueRow(label: 'Lus', value: '${metrics.read}$readRate'),
        if (metrics.bounced > 0)
          KeyValueRow(
            label: 'Adresses en échec',
            value: '${metrics.bounced}',
            tone: PillTone.warning,
          ),
        if (metrics.failed > 0)
          KeyValueRow(
            label: 'Envois échoués',
            value: '${metrics.failed}',
            tone: PillTone.danger,
          ),
        if (metrics.skippedNoEmail > 0)
          KeyValueRow(
            label: 'Sans adresse e-mail',
            value: '${metrics.skippedNoEmail}',
          ),
        if (metrics.suppressed > 0)
          KeyValueRow(label: 'Écartés', value: '${metrics.suppressed}'),
        if (metrics.unsubscribed > 0)
          KeyValueRow(label: 'Désinscrits', value: '${metrics.unsubscribed}'),
      ],
    );
  }
}

class const CampaignAttachmentsSection({
  super.key,
  required final Campaign campaign,
  required final bool busy,
  required final VoidCallback onAdd,
  required final void Function(CampaignAttachment attachment) onRemove,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final editable = campaign.status.editable;
    final full = campaign.attachments.length >= CampaignRules.maxAttachments;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(
          title:
              'Pièces jointes (${campaign.attachments.length}/${CampaignRules.maxAttachments})',
        ),
        if (campaign.attachments.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(
              'Aucune pièce jointe.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: context.palette.textMuted,
              ),
            ),
          )
        else
          RuledGroup(
            children: [
              for (final attachment in campaign.attachments)
                Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.lg),
                  child: Row(
                    children: [
                      ExcludeSemantics(
                        child: Icon(
                          Icons.picture_as_pdf_outlined,
                          size: AppSpacing.icon,
                          color: context.palette.link,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.md,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                attachment.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelLarge,
                              ),
                              Text(
                                Formatters.fileSize(attachment.sizeBytes),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: context.palette.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (editable)
                        AppIconButton(
                          icon: Icons.close_rounded,
                          tooltip: 'Retirer ${attachment.name}',
                          onPressed: busy ? null : () => onRemove(attachment),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        if (editable && !full) ...[
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(
              label: 'Joindre un PDF',
              style: AppButtonStyle.outline,
              onPressed: busy ? null : onAdd,
            ),
          ),
        ],
      ],
    );
  }
}
