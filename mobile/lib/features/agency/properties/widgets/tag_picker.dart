import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../forms/select_field.dart';
import '../models/catalog_tag.dart';
import 'multi_select_field.dart';

class const TagPicker({
  super.key,
  required final List<CatalogTag> tags,
  required final Set<String> selected,
  required final ValueChanged<String> onToggle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (tags.isNotEmpty) {
      return MultiSelectField<String>(
        label: 'Étiquettes',
        options: [
          for (final tag in tags) SelectOption(value: tag.id, label: tag.name),
        ],
        selected: selected,
        onToggle: onToggle,
      );
    }
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.sm,
      children: [
        Text('Étiquettes', style: theme.textTheme.labelLarge),
        Text(
          'Aucune étiquette définie pour cette agence.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: context.palette.textMuted,
          ),
        ),
      ],
    );
  }
}
