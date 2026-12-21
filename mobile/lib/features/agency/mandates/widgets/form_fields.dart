import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/form_sheet.dart';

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
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          label: value == null
              ? 'Choisir une date'
              : Formatters.dateLong(value!),
          style: AppButtonStyle.outline,
          expanded: true,
          onPressed: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: _clamp(value ?? initialDate ?? DateTime.now()),
              firstDate: firstDate,
              lastDate: lastDate,
            );
            if (picked != null) onChanged(picked);
          },
        ),
        FieldError(message: error),
      ],
    );
  }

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
  Widget build(BuildContext context) => Column(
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
