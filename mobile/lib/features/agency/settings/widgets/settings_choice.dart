import 'package:flutter/material.dart';

import '../../org_ui/ag_fields.dart';
import '../../org_ui/ag_overlays.dart';

/// Select de la planche : champ à chevron qui ouvre une feuille de choix.
class const SettingsChoiceField<T>({
  super.key,
  required final String label,
  required final List<(T, String)> options,
  required final T selected,
  required final ValueChanged<T> onSelected,
}) extends StatelessWidget {
  Future<void> _open(BuildContext context) async {
    final picked = await showAgSheet<T>(
      context,
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AgSheetHeader(title: label),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final (value, text) in options)
                  AgSheetOption(
                    label: text,
                    selected: value == selected,
                    checkable: true,
                    onTap: () => Navigator.of(sheet).pop(value),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    if (picked != null) onSelected(picked);
  }

  @override
  Widget build(BuildContext context) {
    final current = options
        .where((option) => option.$1 == selected)
        .map((option) => option.$2)
        .firstOrNull;
    return AgPickerField(
      semanticLabel: label,
      value: current,
      placeholder: 'Choisir',
      onTap: () => _open(context),
    );
  }
}
