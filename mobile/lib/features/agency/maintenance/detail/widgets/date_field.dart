import 'package:flutter/material.dart';

import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/date_wheel.dart';

/// Champ de date : un toucher ouvre le sélecteur, l'erreur s'affiche dessous.
class const DateField({
  super.key,
  required final String label,
  required final DateTime? value,
  required final DateTime firstDate,
  required final DateTime lastDate,
  required final ValueChanged<DateTime?> onChanged,
  final String? error,
  final bool clearable = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final current = value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelLarge),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () async {
                  final initial = current ?? DateTime.now();
                  final picked = await showWheelDate(
                    context: context,
                    initialDate: initial.isBefore(firstDate)
                        ? firstDate
                        : initial.isAfter(lastDate)
                        ? lastDate
                        : initial,
                    firstDate: firstDate,
                    lastDate: lastDate,
                  );
                  if (picked != null) onChanged(picked);
                },
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(AppSpacing.control),
                  alignment: Alignment.centerLeft,
                ),
                child: Text(
                  current == null
                      ? 'Choisir une date'
                      : Formatters.dateLong(current),
                ),
              ),
            ),
            if (clearable && current != null)
              IconButton(
                tooltip: 'Effacer la date',
                onPressed: () => onChanged(null),
                icon: const Icon(Icons.close),
              ),
          ],
        ),
        if (error case final message?)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(color: p.danger),
            ),
          ),
      ],
    );
  }
}

DateTime dayOf(DateTime moment) =>
    DateTime(moment.year, moment.month, moment.day);
