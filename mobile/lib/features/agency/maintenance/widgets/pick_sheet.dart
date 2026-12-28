import 'package:flutter/material.dart';

import '../../forms/select_field.dart';
import '../../shared/planche/planche.dart';

class const PickOption<T>({
  required final T value,
  required final String label,
  final String? sub,
}) {}

/// Feuille de choix d'une valeur, avec titre et recherche fixes.
Future<T?> showPickSheet<T>(
  BuildContext context, {
  required String title,
  required List<PickOption<T>> options,
  required T? selected,
  String emptyMessage = 'Aucun choix disponible.',
}) async {
  if (options.isEmpty) {
    return showPlancheSheet<T>(
      context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PlancheSheetTitle(title),
            PlancheEmpty(title: 'Aucun choix', message: emptyMessage),
          ],
        ),
      ),
    );
  }
  final picked = await showSelectSheet<T>(
    context,
    title: title,
    selected: selected,
    options: [
      for (final option in options)
        SelectOption(
          value: option.value,
          label: option.label,
          hint: option.sub,
        ),
    ],
  );
  return picked?.value;
}
