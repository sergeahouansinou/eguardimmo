import 'package:flutter/material.dart';

import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../forms/date_field.dart';
import '../../forms/field_errors.dart';
import '../../forms/select_field.dart';
import '../../forms/toggle_field.dart';
import '../models/catalog_models.dart';
import 'custom_fields_controller.dart';

class const CustomFieldsEditor({
  super.key,
  required final CustomFieldsController controller,
  required final Map<String, List<CatalogTerm>> terms,
  required final FieldErrors errors,
  final Map<String, String> localErrors = const {},
}) extends StatelessWidget {
  static String errorKey(String key) => 'custom_fields.$key';

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        for (final field in controller.definitions)
          _field(
            context,
            field,
            localErrors[field.key] ?? errors.of(errorKey(field.key)),
          ),
      ],
    ),
  );

  Widget _field(
    BuildContext context,
    CustomFieldDefinition field,
    String? error,
  ) {
    final label = field.isRequired ? '${field.label} *' : field.label;
    final value = controller.valueOf(field.key);
    return switch (field.type) {
      CustomFieldType.text || CustomFieldType.url => AppTextField(
        label: label,
        placeholder: field.label,
        controller: controller.textOf(field.key),
        errorText: error,
        keyboardType: field.type == CustomFieldType.url
            ? TextInputType.url
            : TextInputType.text,
        maxLength: field.type == CustomFieldType.url ? 2048 : 2000,
      ),
      CustomFieldType.number => AppTextField(
        label: label,
        placeholder: '0',
        controller: controller.textOf(field.key),
        errorText: error,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
      ),
      CustomFieldType.money => AppTextField(
        label: '$label (${controller.currencyOf(field)})',
        placeholder: '0',
        controller: controller.textOf(field.key),
        errorText: error,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
      ),
      CustomFieldType.date => DateField(
        label: label,
        value: dayOf(value),
        errorText: error,
        clearable: !field.isRequired,
        onChanged: (day) =>
            controller.set(field.key, day == null ? null : isoDay(day)),
      ),
      CustomFieldType.boolean => ToggleField(
        label: label,
        value: value == true,
        onChanged: (flag) => controller.set(field.key, flag),
      ),
      CustomFieldType.select => SelectField<String>(
        label: label,
        value: value is String ? value : null,
        errorText: error,
        clearable: !field.isRequired,
        options: [
          for (final option in field.options)
            SelectOption(value: option.key, label: option.label),
        ],
        onChanged: (key) => controller.set(field.key, key),
      ),
      CustomFieldType.term => SelectField<String>(
        label: label,
        value: value is String ? value : null,
        errorText: error,
        clearable: !field.isRequired,
        options: [
          for (final term in terms[field.vocabulary] ?? const <CatalogTerm>[])
            SelectOption(value: term.id, label: term.label),
        ],
        onChanged: (id) => controller.set(field.key, id),
      ),
      CustomFieldType.multiselect => _Choices(
        label: label,
        error: error,
        options: field.options,
        selected: value is List<Object?> ? value : const [],
        onToggle: (key) => controller.toggleOption(field.key, key),
      ),
    };
  }
}

class const _Choices({
  required final String label,
  required final String? error,
  required final List<FieldOption> options,
  required final List<Object?> selected,
  required final ValueChanged<String> onToggle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(label, style: theme.textTheme.labelLarge),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final option in options)
              AppChoiceChip(
                label: option.label,
                selected: selected.contains(option.key),
                onSelected: () => onToggle(option.key),
              ),
          ],
        ),
        if (error case final message?)
          Text(
            message,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
      ],
    );
  }
}
