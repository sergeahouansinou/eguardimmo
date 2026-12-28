import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/date_wheel.dart';

/// Sélecteur de jour calendaire : ouvre le sélecteur du système et renvoie la
/// date choisie par [onChanged] ; le serveur reste juge des bornes.
class const DateField({
  super.key,
  required final String label,
  required final DateTime? value,
  required final ValueChanged<DateTime> onChanged,
  final DateTime? firstDate,
  final DateTime? lastDate,
  final String placeholder = 'Choisir une date',
  final String? errorText,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelLarge),
        const SizedBox(height: AppSpacing.sm),
        Semantics(
          button: true,
          label:
              '$label : ${value == null ? placeholder : Formatters.dateLong(value!)}',
          child: InkWell(
            onTap: () async {
              final now = DateTime.now();
              final picked = await showWheelDate(
                context: context,
                initialDate: value ?? now,
                firstDate: firstDate ?? DateTime(now.year - 5),
                lastDate: lastDate ?? DateTime(now.year + 5),
              );
              if (picked != null) onChanged(picked);
            },
            child: InputDecorator(
              decoration: InputDecoration(
                errorText: errorText,
                suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
              ),
              child: Text(
                value == null ? placeholder : Formatters.dateLong(value!),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: value == null ? p.textSubtle : null,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
