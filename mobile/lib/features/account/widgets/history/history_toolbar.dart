import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';

/// Recherche et filtre de statut de l'historique, sur une ligne (`.srch` et
/// `.stf-s`).
class const HistoryToolbar<T>({
  super.key,
  required final TextEditingController controller,
  required final String placeholder,
  required final String searchLabel,
  required final ValueChanged<String> onQuery,
  required final List<PlancheStatusOption<T>> options,
  required final T selected,
  required final ValueChanged<T> onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: PlancheSearchField(
            controller: controller,
            placeholder: placeholder,
            label: searchLabel,
            onChanged: onQuery,
          ),
        ),
        PlancheStatusFilter<T>(
          label: 'Filtrer par statut',
          height: 40,
          maxWidth: 140,
          selected: selected,
          onSelected: onSelected,
          options: options,
        ),
      ],
    );
  }
}
