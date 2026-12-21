import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../models/catalog_tag.dart';

class const TagPicker({
  super.key,
  required final List<CatalogTag> tags,
  required final Set<String> selected,
  required final ValueChanged<String> onToggle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.sm,
      children: [
        Text('Étiquettes', style: theme.textTheme.labelLarge),
        if (tags.isEmpty)
          Text(
            'Aucune étiquette définie pour cette agence.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.palette.textMuted,
            ),
          )
        else
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final tag in tags)
                AppChoiceChip(
                  label: tag.name,
                  selected: selected.contains(tag.id),
                  onSelected: () => onToggle(tag.id),
                ),
            ],
          ),
      ],
    );
  }
}
