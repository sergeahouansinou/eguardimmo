import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/form_sheet.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../forms/select_field.dart';
import '../models/campaign.dart';
import '../models/campaign_audience.dart';
import '../viewmodels/campaign_editor_viewmodel.dart';
import 'campaign_status_pill.dart';

class const AudiencePicker({
  super.key,
  required final CampaignEditorViewModel viewModel,
  required final List<AudienceOption> options,
  final String? error,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selected = viewModel.selectedOption;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Destinataires'),
        SelectField(
          label: 'Audience',
          value: viewModel.audience,
          onChanged: (audience) => viewModel.selectAudience(audience!),
          options: [
            for (final option in options)
              SelectOption(
                value: option.audience,
                label: option.audience.label,
              ),
          ],
        ),
        if (selected != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            selected.detail,
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.palette.textMuted,
            ),
          ),
          if (viewModel.audience == CampaignAudience.tenants &&
              selected.buildings.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Text('Immeubles', style: theme.textTheme.labelLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(
              viewModel.buildingIds.isEmpty
                  ? 'Aucun immeuble choisi : tous les immeubles sont concernés.'
                  : 'Seuls les immeubles choisis sont concernés.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: context.palette.textMuted,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            ChoiceWrap(
              children: [
                for (final building in selected.buildings)
                  AppChoiceChip(
                    label: '${building.name} · ${building.count}',
                    selected: viewModel.buildingIds.contains(building.id),
                    onSelected: () => viewModel.toggleBuilding(building.id),
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          _Estimate(
            recipients: selected.recipientsFor(viewModel.buildingIds),
            withoutEmail: selected.withoutEmailFor(viewModel.buildingIds),
          ),
        ],
        if (error case final message?) ...[
          const SizedBox(height: AppSpacing.sm),
          InlineMessage(message: message),
        ],
      ],
    );
  }
}

class const _Estimate({
  required final int recipients,
  required final int withoutEmail,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => InlineMessage(
    tone: PillTone.info,
    message: withoutEmail > 0
        ? '${recipientsLabel(recipients)} environ, dont $withoutEmail sans adresse e-mail (ignorés à l’envoi).'
        : '${recipientsLabel(recipients)} environ.',
  );
}
