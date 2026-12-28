import 'package:flutter/material.dart';

import '../../../../core/widgets/date_wheel.dart';
import '../../forms/select_field.dart';
import '../../shared/planche/planche.dart';
import '../models/date_input.dart';

class const PlancheChoiceField<T>({
  super.key,
  required final String label,
  required final List<SelectOption<T>> options,
  required final T? value,
  required final ValueChanged<T> onSelected,
  final String placeholder = 'Choisir',
  final bool required = false,
  final bool stacked = false,
  final String? error,
  final int searchFrom = 8,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final current = [
      for (final option in options)
        if (option.value == value) option,
    ].firstOrNull;
    return PlancheField(
      label: label,
      required: required,
      stacked: stacked,
      error: error,
      child: PlancheSelectField(
        value: current?.label,
        placeholder: placeholder,
        semanticLabel: label,
        invalid: error != null,
        onTap: () async {
          final picked = await showSelectSheet<T>(
            context,
            title: label,
            options: options,
            selected: value,
            searchFrom: searchFrom,
          );
          if (picked != null) onSelected(picked.value);
        },
      ),
    );
  }
}

class const PlancheDateField({
  super.key,
  required final String label,
  required final DateTime? value,
  required final ValueChanged<DateTime?> onChanged,
  final bool required = false,
  final bool stacked = false,
  final bool clearable = false,
  final String? error,
  final DateTime? firstDate,
  final DateTime? lastDate,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheField(
      label: label,
      required: required,
      stacked: stacked,
      error: error,
      child: Row(
        children: [
          Expanded(
            child: PlancheSelectField(
              value: value == null ? null : DateInput.format(value!),
              placeholder: 'Choisir',
              semanticLabel: label,
              invalid: error != null,
              onTap: () async {
                final picked = await showWheelDate(
                  context: context,
                  helpText: label,
                  initialDate: value,
                  firstDate: firstDate ?? DateTime(2001),
                  lastDate: lastDate ?? DateTime(2099, 12, 31),
                );
                if (picked != null) onChanged(picked);
              },
            ),
          ),
          if (clearable && value != null)
            PlancheHeaderAction(
              icon: PlancheIcons.close,
              tooltip: 'Effacer : $label',
              onPressed: () => onChanged(null),
            ),
        ],
      ),
    );
  }
}

class const PlancheTimeField({
  super.key,
  required final String label,
  required final TimeOfDay? value,
  required final TimeOfDay initial,
  required final ValueChanged<TimeOfDay> onChanged,
  final bool required = false,
  final String? error,
}) extends StatelessWidget {
  static String format(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return PlancheField(
      label: label,
      required: required,
      error: error,
      child: PlancheSelectField(
        value: value == null ? null : format(value!),
        placeholder: 'Choisir',
        semanticLabel: label,
        invalid: error != null,
        onTap: () async {
          final picked = await showWheelTime(
            context: context,
            helpText: label,
            initialTime: value ?? initial,
          );
          if (picked != null) onChanged(picked);
        },
      ),
    );
  }
}
