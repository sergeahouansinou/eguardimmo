import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/date_wheel.dart';
import '../../../../core/widgets/form_sheet.dart';
import '../../forms/select_field.dart' as forms;
import '../models/certificate_type.dart';
import '../viewmodels/certificate_form_viewmodel.dart';
import 'form_fields.dart';

/// Champs propres au type de pièce, construits sur son `data_schema` : choix
/// fermé en pastilles, oui/non, date, nombre ou texte. À recréer (clé = type)
/// quand le type change.
class const DynamicFields({
  super.key,
  required final CertificateType type,
  required final CertificateFormViewModel form,
}) extends StatefulWidget {
  @override
  State<DynamicFields> createState() => _DynamicFieldsState();
}

class _DynamicFieldsState() extends State<DynamicFields> {
  late final Map<String, TextEditingController> _controllers = {
    for (final field in widget.type.fields)
      if (field.kind == FieldKind.string ||
          field.kind == FieldKind.integer ||
          field.kind == FieldKind.number)
        if (field.choices.isEmpty)
          field.key: TextEditingController(
            text: widget.form.valueOf(field.key) ?? '',
          ),
  };

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate(CertificateField field) async {
    final current = DateTime.tryParse(widget.form.valueOf(field.key) ?? '');
    final picked = await showWheelDate(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
    );
    if (picked != null) {
      widget.form.setValue(field.key, Formatters.isoDate(picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    final form = widget.form;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [
        for (final field in widget.type.fields)
          _build(field, form.errorOf('values.${field.key}')),
      ],
    );
  }

  Widget _build(CertificateField field, String? error) {
    final form = widget.form;
    final label = CertificateFieldLabels.of(field.key);
    final value = form.valueOf(field.key);
    if (field.choices.isNotEmpty || field.kind == FieldKind.boolean) {
      final choices = field.kind == FieldKind.boolean
          ? const {'true': 'Oui', 'false': 'Non'}
          : {for (final choice in field.choices) choice: choice};
      return _ChoiceField(
        label: label,
        optional: !field.isRequired,
        error: error,
        choices: choices,
        selected: value,
        onChanged: (next) => form.setValue(
          field.key,
          next == value && !field.isRequired ? null : next,
        ),
      );
    }
    if (field.kind == FieldKind.date) {
      final date = DateTime.tryParse(value ?? '');
      return SelectField(
        label: label,
        optional: !field.isRequired,
        placeholder: 'Choisir une date',
        value: date == null ? null : Formatters.dateLong(date),
        error: error,
        icon: Icons.calendar_today_outlined,
        onTap: () => _pickDate(field),
        onClear: field.isRequired ? null : () => form.setValue(field.key, null),
      );
    }
    return LabeledTextField(
      label: label,
      optional: !field.isRequired,
      controller: _controllers[field.key]!,
      onChanged: (text) => form.setValue(field.key, text),
      error: error,
      keyboardType: switch (field.kind) {
        FieldKind.integer => TextInputType.number,
        FieldKind.number => const TextInputType.numberWithOptions(
          decimal: true,
        ),
        _ => TextInputType.text,
      },
    );
  }
}

class const _ChoiceField({
  required final String label,
  required final bool optional,
  required final Map<String, String> choices,
  required final String? selected,
  required final ValueChanged<String> onChanged,
  final String? error,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => choices.length > 3
      ? forms.SelectField<String>(
          label: optional ? '$label (facultatif)' : label,
          options: [
            for (final entry in choices.entries)
              forms.SelectOption(value: entry.key, label: entry.value),
          ],
          value: selected,
          errorText: error,
          onChanged: (value) {
            if (value != null) onChanged(value);
          },
        )
      : Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FieldLabel(label, optional: optional),
            ChoiceWrap(
              children: [
                for (final entry in choices.entries)
                  AppChoiceChip(
                    label: entry.value,
                    selected: entry.key == selected,
                    onSelected: () => onChanged(entry.key),
                  ),
              ],
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Text(
                  error!,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: context.palette.danger),
                ),
              ),
          ],
        );
}
