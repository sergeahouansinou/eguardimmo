import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/date_wheel.dart';
import '../../../../core/widgets/form_sheet.dart';
import '../../compliance/widgets/form_fields.dart' show SelectField;
import '../../forms/select_field.dart' as forms;

class const FieldError({super.key, required final String? message})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final text = message;
    if (text == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: context.palette.onDangerSoft),
      ),
    );
  }
}

/// Champ texte avec le message de validation du client ou du serveur dessous.
class const ErrorTextField({
  super.key,
  required final String label,
  required final String placeholder,
  required final TextEditingController controller,
  final String? error,
  final TextInputType? keyboardType,
  final int maxLines = 1,
  final int? maxLength,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppTextField(
        label: label,
        placeholder: placeholder,
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        maxLength: maxLength,
      ),
      FieldError(message: error),
    ],
  );
}

class const DateField({
  super.key,
  required final String label,
  required final DateTime? value,
  required final ValueChanged<DateTime> onChanged,
  required final DateTime firstDate,
  required final DateTime lastDate,
  final String? error,
  final DateTime? initialDate,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SelectField(
    label: label,
    placeholder: 'Choisir une date',
    value: value == null ? null : Formatters.dateLong(value!),
    error: error,
    icon: Icons.calendar_today_outlined,
    onTap: () async {
      final picked = await showWheelDate(
        context: context,
        initialDate: _clamp(value ?? initialDate ?? DateTime.now()),
        firstDate: firstDate,
        lastDate: lastDate,
      );
      if (picked != null) onChanged(picked);
    },
  );

  DateTime _clamp(DateTime date) => date.isBefore(firstDate)
      ? firstDate
      : date.isAfter(lastDate)
      ? lastDate
      : date;
}

class const ChoiceField<T>({
  super.key,
  required final String label,
  required final List<T> values,
  required final T? selected,
  required final String Function(T value) labelOf,
  required final ValueChanged<T> onChanged,
  final String? error,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => values.length > 3
      ? forms.SelectField<T>(
          label: label,
          options: [
            for (final value in values)
              forms.SelectOption(value: value, label: labelOf(value)),
          ],
          value: selected,
          errorText: error,
          onChanged: (value) {
            if (value != null) onChanged(value);
          },
        )
      : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(label, style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: AppSpacing.sm),
            ChoiceWrap(
              children: [
                for (final value in values)
                  AppChoiceChip(
                    label: labelOf(value),
                    selected: value == selected,
                    onSelected: () => onChanged(value),
                  ),
              ],
            ),
            FieldError(message: error),
          ],
        );
}

String? firstError(Map<String, List<String>> errors, Iterable<String> keys) {
  for (final key in keys) {
    final messages = errors[key];
    if (messages != null && messages.isNotEmpty) return messages.first;
  }
  return null;
}
