import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';

/// Champ de date : le sélecteur du système s'ouvre au toucher.
class const DateField({
  super.key,
  required final String label,
  required final DateTime? value,
  required final ValueChanged<DateTime?> onChanged,
  required final DateTime firstDate,
  required final DateTime lastDate,
  final DateTime? initialDate,
  final String? errorText,
  final bool clearable = false,
}) extends StatelessWidget {
  Future<void> _pick(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: value ?? initialDate ?? firstDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked != null) {
      onChanged(DateTime(picked.year, picked.month, picked.day));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final current = value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelLarge),
        const SizedBox(height: AppSpacing.sm),
        Semantics(
          button: true,
          label: label,
          child: InkWell(
            onTap: () => _pick(context),
            child: InputDecorator(
              decoration: InputDecoration(
                errorText: errorText,
                suffixIcon: clearable && current != null
                    ? IconButton(
                        tooltip: 'Effacer la date',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => onChanged(null),
                      )
                    : const Icon(Icons.calendar_today_outlined),
              ),
              child: Text(
                current == null
                    ? 'Choisir une date'
                    : Formatters.dateLong(current),
                style: theme.textTheme.bodyLarge,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
