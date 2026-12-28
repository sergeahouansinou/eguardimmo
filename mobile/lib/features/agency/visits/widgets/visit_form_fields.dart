import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/form_sheet.dart';
import '../../forms/select_field.dart';
import '../../shared/lookup_models.dart';
import '../../shared/lookup_service.dart';
import '../../shared/remote_picker.dart';

class const PlacePickers({
  super.key,
  required final LookupService lookup,
  required final String organization,
  required final String? propertyId,
  required final String? propertyLabel,
  required final String? unitId,
  required final String? unitLabel,
  required final ValueChanged<PropertyOption?> onProperty,
  required final ValueChanged<UnitOption?> onUnit,
  final String? propertyError,
  final String? unitError,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [
        RemotePickerField<PropertyOption>(
          label: 'Bien',
          valueLabel: propertyLabel,
          placeholder: 'Choisir un bien',
          clearable: true,
          errorText: propertyError,
          search: (query) async => [
            for (final property in await lookup.properties(
              organization,
              q: query,
            ))
              SelectOption(
                value: property,
                label: property.name,
                hint: property.city,
              ),
          ],
          onChanged: (option) => onProperty(option?.value),
        ),
        RemotePickerField<UnitOption>(
          label: 'Lot',
          valueLabel: unitLabel,
          placeholder: 'Choisir un lot',
          clearable: true,
          errorText: unitError,
          search: (query) async => [
            for (final unit in await lookup.units(
              organization,
              q: query,
              propertyId: propertyId,
            ))
              SelectOption(
                value: unit,
                label: unit.title,
                hint: unit.typeLabel,
              ),
          ],
          onChanged: (option) => onUnit(option?.value),
        ),
      ],
    );
  }
}

class const ChoiceGroup<T>({
  super.key,
  required final String label,
  required final List<T> options,
  required final T selected,
  required final String Function(T option) labelOf,
  required final ValueChanged<T> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (options.length > 3) {
      return SelectField<T>(
        label: label,
        options: [
          for (final option in options)
            SelectOption(value: option, label: labelOf(option)),
        ],
        value: selected,
        onChanged: (value) => onChanged(value as T),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.sm,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        ChoiceWrap(
          children: [
            for (final option in options)
              AppChoiceChip(
                label: labelOf(option),
                selected: option == selected,
                onSelected: () => onChanged(option),
              ),
          ],
        ),
      ],
    );
  }
}
