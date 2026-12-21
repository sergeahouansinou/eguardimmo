import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/form_sheet.dart';
import '../models/listing_enums.dart';

class const AmenityPicker({
  super.key,
  required final Set<Amenity> selected,
  required final ValueChanged<Amenity> onToggle,
  final String? errorText,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.sm,
      children: [
        Text('Équipements', style: theme.textTheme.labelLarge),
        ChoiceWrap(
          children: [
            for (final amenity in Amenity.values)
              AppChoiceChip(
                label: amenity.label,
                selected: selected.contains(amenity),
                onSelected: () => onToggle(amenity),
              ),
          ],
        ),
        if (errorText != null)
          Text(
            errorText!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
      ],
    );
  }
}
