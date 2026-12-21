import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_spacing.dart';

/// Liste déroulante à libellé, option vide facultative (« Tous… »).
class const SelectField<T>({
  super.key,
  required final String label,
  required final T? value,
  required final List<(T, String)> options,
  required final ValueChanged<T?> onChanged,
  final String? emptyLabel,
  final String placeholder = 'Choisir',
  final String? errorText,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelLarge),
        const SizedBox(height: AppSpacing.sm),
        DropdownButtonFormField<T?>(
          key: ValueKey('$label|$value'),
          initialValue: value,
          isExpanded: true,
          decoration: InputDecoration(
            hintText: placeholder,
            errorText: errorText,
          ),
          items: [
            if (emptyLabel case final empty?)
              DropdownMenuItem<T?>(child: Text(empty)),
            for (final (option, text) in options)
              DropdownMenuItem<T?>(
                value: option,
                child: Text(text, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: onChanged,
        ),
      ],
    );
  }
}
