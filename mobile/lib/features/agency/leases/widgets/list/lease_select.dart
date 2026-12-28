import 'package:flutter/material.dart';

import '../../../forms/select_field.dart';
import '../../../kit/kit_fields.dart';

/// Choix d'une valeur dans une feuille, à la place d'une rangée de pastilles.
class const LeaseSelect<T>({
  super.key,
  required final String label,
  required final List<SelectOption<T>> options,
  required final T selected,
  required final ValueChanged<T> onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final current = [
      for (final option in options)
        if (option.value == selected) option.label,
    ].firstOrNull;
    return KitPickField(
      value: current,
      placeholder: 'Choisir',
      semanticLabel: label,
      onTap: () async {
        final picked = await showSelectSheet<T>(
          context,
          title: label,
          options: options,
          selected: selected,
        );
        if (picked != null) onSelected(picked.value);
      },
    );
  }
}
