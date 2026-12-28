import 'package:flutter/material.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/date_wheel.dart';

/// Jour `AAAA-MM-JJ` tel que l'attend l'API.
String isoDay(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

class const DateField({
  super.key,
  required final String label,
  required final DateTime? value,
  required final ValueChanged<DateTime?> onChanged,
  final String placeholder = 'Choisir une date',
  final String? errorText,
  final bool clearable = false,
  final DateTime? firstDate,
  final DateTime? lastDate,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    Future<void> open() async {
      final now = DateTime.now();
      final picked = await showWheelDate(
        context: context,
        initialDate: value ?? now,
        firstDate: firstDate ?? DateTime(2000),
        lastDate: lastDate ?? DateTime(now.year + 30),
      );
      if (picked != null) {
        onChanged(DateTime(picked.year, picked.month, picked.day));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelLarge),
        const SizedBox(height: AppSpacing.sm),
        Semantics(
          button: true,
          label:
              '$label : ${value == null ? placeholder : Formatters.dateLong(value!)}',
          excludeSemantics: true,
          child: InkWell(
            borderRadius: AppRadius.field,
            onTap: open,
            child: InputDecorator(
              decoration: InputDecoration(
                errorText: errorText,
                suffixIcon: clearable && value != null
                    ? IconButton(
                        tooltip: 'Effacer',
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () => onChanged(null),
                      )
                    : const Icon(Icons.calendar_today_outlined, size: 18),
              ),
              child: Text(
                value == null ? placeholder : Formatters.dateLong(value!),
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: value == null ? p.textSubtle : p.text,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
