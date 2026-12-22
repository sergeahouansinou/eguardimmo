import 'package:flutter/material.dart';

import 'planche_field_frame.dart';
import 'planche_icons.dart';
import 'planche_sheet.dart';
import 'planche_style.dart';

/// Option d'un [PlancheSelectField].
class const PlancheOption<T>({
  required final T value,
  required final String label,
  final IconData? icon,
}) {}

/// Champ à choix `button.inp` : montre la valeur choisie et un chevron, ouvre
/// une feuille d'options (coche sur l'option courante) au toucher.
class const PlancheSelectField<T>({
  super.key,
  required final String label,
  required final String placeholder,
  required final List<PlancheOption<T>> options,
  required final T? selected,
  required final ValueChanged<T> onSelected,
  final String? sheetTitle,
  final bool isRequired = false,
  final String? error,
  final String? helper,
  final bool enabled = true,
}) extends StatelessWidget {
  Future<void> _open(BuildContext context) async {
    final picked = await showPlancheSheet<PlancheOption<T>>(
      context,
      title: sheetTitle ?? label,
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final option in options)
            PlancheSheetOption(
              label: option.label,
              icon: option.icon,
              selected: option.value == selected,
              onTap: () => Navigator.of(sheet).pop(option),
            ),
        ],
      ),
    );
    if (picked != null) onSelected(picked.value);
  }

  @override
  Widget build(BuildContext context) {
    String? current;
    for (final option in options) {
      if (option.value == selected) current = option.label;
    }
    final shown = current;
    return Semantics(
      button: true,
      enabled: enabled,
      onTap: enabled ? () => _open(context) : null,
      child: PlancheFieldFrame(
        label: label,
        isRequired: isRequired,
        error: error,
        helper: helper,
        onTap: enabled ? () => _open(context) : null,
        trailing: const Padding(
          padding: EdgeInsets.only(left: 8),
          child: Icon(
            PlancheIcons.chevronDown,
            size: 16,
            color: PlancheColors.muted,
          ),
        ),
        input: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            shown ?? placeholder,
            style: PlancheText.input.copyWith(
              color: shown == null ? PlancheColors.muted : PlancheColors.text,
            ),
          ),
        ),
      ),
    );
  }
}
