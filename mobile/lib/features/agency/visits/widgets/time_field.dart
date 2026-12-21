import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../models/visit_format.dart';

class const TimeField({
  super.key,
  required final String label,
  required final String? value,
  required final ValueChanged<String> onChanged,
  final String placeholder = 'Choisir une heure',
  final String? errorText,
}) extends StatelessWidget {
  TimeOfDay get _initial {
    final parts = value?.split(':');
    final hour = parts == null ? null : int.tryParse(parts.first);
    final minute = parts != null && parts.length == 2
        ? int.tryParse(parts[1])
        : null;
    return hour == null || minute == null
        ? const TimeOfDay(hour: 10, minute: 0)
        : TimeOfDay(hour: hour, minute: minute);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    Future<void> open() async {
      final picked = await showTimePicker(
        context: context,
        initialTime: _initial,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child ?? const SizedBox.shrink(),
        ),
      );
      if (picked != null) {
        onChanged(VisitFormat.time(picked.hour, picked.minute));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelLarge),
        const SizedBox(height: AppSpacing.sm),
        Semantics(
          button: true,
          label: '$label : ${value ?? placeholder}',
          excludeSemantics: true,
          child: InkWell(
            borderRadius: AppRadius.field,
            onTap: open,
            child: InputDecorator(
              decoration: InputDecoration(
                errorText: errorText,
                suffixIcon: const Icon(Icons.schedule_rounded, size: 18),
              ),
              child: Text(
                value ?? placeholder,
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
