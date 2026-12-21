import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/form_sheet.dart';
import '../../../forms/date_field.dart';
import '../../../forms/number_input.dart';
import '../../../forms/select_field.dart';
import '../../../forms/toggle_field.dart';
import '../../models/lease_regime.dart';
import 'lease_text_field.dart';

typedef FieldWrite = void Function(String key, Object? value);

class const JurisdictionInputs({
  super.key,
  required final List<JurisdictionField> fields,
  required final Map<String, Object?> values,
  required final FieldWrite onWrite,
  required final String? Function(String key) errorOf,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.lg,
    children: [
      for (final field in fields)
        switch (field.type) {
          JurisdictionFieldType.boolean => ToggleField(
            key: ValueKey(field.key),
            label: field.label,
            value: values[field.key] == true,
            onChanged: (value) => onWrite(field.key, value),
          ),
          JurisdictionFieldType.choice => SelectField<String>(
            key: ValueKey(field.key),
            label: field.label,
            clearable: true,
            options: [
              for (final option in field.options)
                SelectOption(value: option, label: field.optionLabel(option)),
            ],
            value: values[field.key] as String?,
            errorText: errorOf('jurisdiction_data.${field.key}'),
            onChanged: (value) => onWrite(field.key, value),
          ),
          JurisdictionFieldType.integer => LeaseTextField(
            key: ValueKey(field.key),
            label: field.label,
            placeholder: field.placeholder,
            initial: values[field.key] == null ? '' : '${values[field.key]}',
            keyboardType: TextInputType.number,
            errorText: errorOf('jurisdiction_data.${field.key}'),
            onChanged: (text) => onWrite(field.key, NumberInput.integer(text)),
          ),
          JurisdictionFieldType.text => LeaseTextField(
            key: ValueKey(field.key),
            label: field.label,
            placeholder: field.placeholder,
            initial: values[field.key] is String
                ? values[field.key]! as String
                : '',
            errorText: errorOf('jurisdiction_data.${field.key}'),
            onChanged: (text) => onWrite(field.key, text.trim()),
          ),
        },
    ],
  );
}

class const CustomFieldInputs({
  super.key,
  required final List<CustomField> fields,
  required final Map<String, List<TermOption>> vocabularies,
  required final Map<String, Object?> values,
  required final String currency,
  required final FieldWrite onWrite,
  required final String? Function(String key) errorOf,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.lg,
    children: [for (final field in fields) _input(context, field)],
  );

  Widget _input(BuildContext context, CustomField field) {
    final label = field.required ? '${field.label} *' : field.label;
    final error = errorOf('custom_fields.${field.key}');
    final value = values[field.key];
    return switch (field.type) {
      CustomFieldType.text || CustomFieldType.url => LeaseTextField(
        key: ValueKey(field.key),
        label: label,
        placeholder: field.type == CustomFieldType.url
            ? 'https://exemple.fr'
            : 'Saisissez une valeur',
        initial: value is String ? value : '',
        keyboardType: field.type == CustomFieldType.url
            ? TextInputType.url
            : null,
        errorText: error,
        onChanged: (text) => onWrite(field.key, text.trim()),
      ),
      CustomFieldType.number => LeaseTextField(
        key: ValueKey(field.key),
        label: label,
        placeholder: '12',
        initial: value == null ? '' : '$value',
        keyboardType: decimalKeyboard,
        errorText: error,
        onChanged: (text) {
          final cleaned = text.trim().replaceAll(',', '.');
          onWrite(field.key, num.tryParse(cleaned));
        },
      ),
      CustomFieldType.money => LeaseTextField(
        key: ValueKey(field.key),
        label: '$label ($currency)',
        placeholder: Formatters.decimalsFor(currency) == 0 ? '850' : '850,00',
        initial: value is Map<String, Object?> && value['amount'] is int
            ? NumberInput.minorToText(
                value['amount']! as int,
                decimals: Formatters.decimalsFor(currency),
              )
            : '',
        keyboardType: decimalKeyboard,
        errorText: error,
        onChanged: (text) {
          final minor = NumberInput.minor(
            text,
            decimals: Formatters.decimalsFor(currency),
          );
          onWrite(
            field.key,
            minor == null ? null : {'amount': minor, 'currency': currency},
          );
        },
      ),
      CustomFieldType.date => DateField(
        key: ValueKey(field.key),
        label: label,
        value: value is String ? DateTime.tryParse(value) : null,
        clearable: true,
        errorText: error,
        onChanged: (date) =>
            onWrite(field.key, date == null ? null : isoDay(date)),
      ),
      CustomFieldType.boolean => ToggleField(
        key: ValueKey(field.key),
        label: label,
        value: value == true,
        onChanged: (flag) => onWrite(field.key, flag),
      ),
      CustomFieldType.select => SelectField<String>(
        key: ValueKey(field.key),
        label: label,
        clearable: !field.required,
        options: [
          for (final option in field.options)
            SelectOption(value: option.key, label: option.label),
        ],
        value: value is String ? value : null,
        errorText: error,
        onChanged: (key) => onWrite(field.key, key),
      ),
      CustomFieldType.term => SelectField<String>(
        key: ValueKey(field.key),
        label: label,
        clearable: !field.required,
        options: [
          for (final term
              in vocabularies[field.vocabulary] ?? const <TermOption>[])
            SelectOption(value: term.id, label: term.label),
        ],
        value: value is String ? value : null,
        errorText: error,
        onChanged: (id) => onWrite(field.key, id),
      ),
      CustomFieldType.multiselect => _Multi(
        key: ValueKey(field.key),
        field: field,
        label: label,
        selected: value is List<Object?>
            ? value.whereType<String>().toSet()
            : {},
        errorText: error,
        onChanged: (keys) => onWrite(field.key, keys.isEmpty ? null : keys),
      ),
    };
  }
}

class const _Multi({
  super.key,
  required final CustomField field,
  required final String label,
  required final Set<String> selected,
  required final String? errorText,
  required final ValueChanged<List<String>> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.sm,
    children: [
      Text(label, style: Theme.of(context).textTheme.labelLarge),
      ChoiceWrap(
        children: [
          for (final option in field.options)
            AppChoiceChip(
              label: option.label,
              selected: selected.contains(option.key),
              onSelected: () => onChanged([
                for (final candidate in field.options)
                  if (candidate.key == option.key
                      ? !selected.contains(candidate.key)
                      : selected.contains(candidate.key))
                    candidate.key,
              ]),
            ),
        ],
      ),
      if (errorText case final message?)
        Text(
          message,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: Theme.of(context).colorScheme.error),
        ),
    ],
  );
}
