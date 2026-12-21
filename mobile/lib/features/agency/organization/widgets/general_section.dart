import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/nav_tile.dart';
import '../../../../core/widgets/ruled.dart';
import '../models/organization.dart';
import '../models/organization_labels.dart';
import '../viewmodels/organization_viewmodel.dart';
import 'choice_sheet.dart';
import 'organization_write.dart';

class const GeneralSection({
  super.key,
  required final Organization organization,
  required final bool canEdit,
  required final ValueChanged<String?> onFailure,
}) extends StatelessWidget {
  Future<void> _chooseTimezone(BuildContext context) async {
    final viewModel = context.read<OrganizationViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    const known = OrganizationLabels.timezones;
    final current = organization.timezone;
    final chosen = await showChoiceSheet<String>(
      context,
      title: 'Fuseau horaire',
      intro: 'Il fixe l’heure des échéances, des relances et des documents.',
      selected: current,
      options: [
        if (!known.any((choice) => choice.id == current))
          ChoiceOption(value: current, label: current),
        for (final choice in known)
          ChoiceOption(value: choice.id, label: choice.label),
      ],
    );
    if (chosen == null || chosen == current || !context.mounted) return;
    final saved = await organizationWrite<Object>(
      context,
      () => viewModel.updateTimezone(chosen),
      onFailure: onFailure,
    );
    if (saved) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Fuseau horaire enregistré.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final timezone = OrganizationLabels.timezone(organization.timezone);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Général'),
        RuledGroup(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: KeyValueRow(
                label: 'Pays',
                value: OrganizationLabels.country(organization.country),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: KeyValueRow(label: 'Devise', value: organization.currency),
            ),
            if (canEdit)
              NavTile(
                icon: Icons.public_rounded,
                title: 'Fuseau horaire',
                subtitle: timezone,
                onTap: () => _chooseTimezone(context),
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: KeyValueRow(label: 'Fuseau horaire', value: timezone),
              ),
          ],
        ),
      ],
    );
  }
}
