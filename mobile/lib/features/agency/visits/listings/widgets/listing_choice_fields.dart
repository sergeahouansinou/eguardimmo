import 'package:flutter/material.dart';

import '../../../../../core/theme/app_radius.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../forms/select_field.dart';
import '../../../properties/widgets/multi_select_field.dart';
import '../models/listing_enums.dart';

class const AmenityPicker({
  super.key,
  required final Set<Amenity> selected,
  required final ValueChanged<Amenity> onToggle,
  final String? errorText,
}) extends StatelessWidget {
  Future<void> _open(BuildContext context) => showMultiSelectSheet<Amenity>(
    context,
    title: 'Équipements',
    options: [
      for (final amenity in Amenity.values)
        SelectOption(value: amenity, label: amenity.label),
    ],
    selected: selected,
    onToggle: onToggle,
    searchFrom: 0,
    doneLabel: 'Valider',
    emptyLabel: null,
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final chosen = [
      for (final amenity in Amenity.values)
        if (selected.contains(amenity)) amenity.label,
    ];
    final summary = chosen.isEmpty ? 'Aucun' : chosen.join(', ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.sm,
      children: [
        Text('Équipements', style: theme.textTheme.labelLarge),
        Semantics(
          button: true,
          label: 'Équipements : $summary',
          excludeSemantics: true,
          child: InkWell(
            borderRadius: AppRadius.field,
            onTap: () => _open(context),
            child: InputDecorator(
              decoration: InputDecoration(
                errorText: errorText,
                suffixIcon: const Icon(Icons.expand_more_rounded),
              ),
              child: Text(
                summary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyLarge,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
