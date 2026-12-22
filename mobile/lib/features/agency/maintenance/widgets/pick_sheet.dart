import 'package:flutter/material.dart';

import '../../shared/planche/planche.dart';

class const PickOption<T>({
  required final T value,
  required final String label,
  final String? sub,
}) {}

/// Feuille de choix d'une valeur : titre du champ, une ligne par option avec
/// coche sur l'option courante.
Future<T?> showPickSheet<T>(
  BuildContext context, {
  required String title,
  required List<PickOption<T>> options,
  required T? selected,
  String emptyMessage = 'Aucun choix disponible.',
}) => showPlancheSheet<T>(
  context,
  maxHeightFactor: .7,
  builder: (sheet) => SafeArea(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PlancheSheetTitle(title),
        Flexible(
          child: SingleChildScrollView(
            child: options.isEmpty
                ? PlancheEmpty(title: 'Aucun choix', message: emptyMessage)
                : Column(
                    children: [
                      for (final option in options)
                        PlancheSheetOption(
                          label: option.label,
                          sub: option.sub,
                          selected: option.value == selected,
                          onTap: () => Navigator.of(sheet).pop(option.value),
                        ),
                    ],
                  ),
          ),
        ),
      ],
    ),
  ),
);
