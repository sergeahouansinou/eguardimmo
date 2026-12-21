import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../forms/date_field.dart';
import '../../../forms/select_field.dart';
import '../../../forms/toggle_field.dart';
import '../../models/lease_enums.dart';
import '../../viewmodels/lease_form_viewmodel.dart';
import 'lease_dynamic_fields.dart';
import 'lease_text_field.dart';

class const LeaseStepConditions({
  super.key,
  required final LeaseFormViewModel viewModel,
  required final LeaseFormContext lists,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final draft = viewModel.draft;
    final regime = draft.regime;
    final defaults = regime?.defaults;
    final maximum = defaults?.maximumDurationMonths;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [
        DateField(
          label: 'Date de début',
          value: draft.startsOn,
          errorText: viewModel.errorOf('starts_on'),
          lastDate: DateTime(2100, 12, 31),
          onChanged: (date) =>
              viewModel.update((d) => d.startsOn = date, clears: 'starts_on'),
        ),
        LeaseTextField(
          label: 'Durée (mois)',
          placeholder: '${defaults?.durationMonths ?? 36}',
          initial: draft.durationText,
          keyboardType: TextInputType.number,
          errorText: viewModel.errorOf('duration_months'),
          onChanged: (text) => draft.durationText = text,
        ),
        if (defaults != null)
          Text(
            maximum == null
                ? 'Minimum ${defaults.minimumDurationMonths} mois.'
                : 'De ${defaults.minimumDurationMonths} à $maximum mois.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ToggleField(
          label: 'Reconduction tacite',
          hint: 'Le bail se poursuit sans terme fixé à l’échéance.',
          value: draft.tacitRenewal,
          onChanged: (value) => viewModel.update((d) => d.tacitRenewal = value),
        ),
        const SectionLabel(title: 'Échéance et paiement'),
        LeaseTextField(
          label: 'Jour d’échéance (1 à 28)',
          placeholder: '5',
          initial: draft.dueDayText,
          keyboardType: TextInputType.number,
          errorText: viewModel.errorOf('due_day'),
          onChanged: (text) => draft.dueDayText = text,
        ),
        SelectField<Periodicity>(
          label: 'Périodicité',
          options: [
            for (final value in Periodicity.values)
              SelectOption(value: value, label: value.label),
          ],
          value: draft.periodicity,
          errorText: viewModel.errorOf('periodicity'),
          onChanged: (value) {
            if (value != null) viewModel.update((d) => d.periodicity = value);
          },
        ),
        SelectField<BillingTiming>(
          label: 'Terme de paiement',
          options: [
            for (final value in BillingTiming.values)
              SelectOption(value: value, label: value.label),
          ],
          value: draft.billingTiming,
          errorText: viewModel.errorOf('billing_timing'),
          onChanged: (value) {
            if (value != null) viewModel.update((d) => d.billingTiming = value);
          },
        ),
        _PaymentMethod(viewModel: viewModel),
        if (regime != null && regime.fields.isNotEmpty) ...[
          const SectionLabel(title: 'Conditions du régime'),
          JurisdictionInputs(
            fields: regime.fields,
            values: draft.jurisdictionData,
            errorOf: viewModel.errorOf,
            onWrite: (key, value) => viewModel.update(
              (d) => value == null || value == ''
                  ? d.jurisdictionData.remove(key)
                  : d.jurisdictionData[key] = value,
            ),
          ),
        ],
        if (lists.customFields.isNotEmpty) ...[
          const SectionLabel(title: 'Champs personnalisés'),
          _Custom(viewModel: viewModel, lists: lists),
        ],
        _Note(viewModel: viewModel),
      ],
    );
  }
}

class const _PaymentMethod({required final LeaseFormViewModel viewModel})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SelectField<PaymentMethod>(
    label: 'Mode de paiement',
    clearable: true,
    placeholder: 'Non précisé',
    options: [
      for (final value in PaymentMethod.values)
        SelectOption(value: value, label: value.label),
    ],
    value: viewModel.draft.paymentMethod,
    errorText: viewModel.errorOf('payment_method'),
    onChanged: (value) => viewModel.update((d) => d.paymentMethod = value),
  );
}

class const _Custom({
  required final LeaseFormViewModel viewModel,
  required final LeaseFormContext lists,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => CustomFieldInputs(
    fields: lists.customFields,
    vocabularies: lists.vocabularies,
    values: viewModel.draft.customFields,
    currency: viewModel.draft.regime?.currency ?? 'EUR',
    errorOf: viewModel.errorOf,
    onWrite: (key, value) => viewModel.update(
      (d) => value == null || value == ''
          ? d.customFields.remove(key)
          : d.customFields[key] = value,
    ),
  );
}

class const _Note({required final LeaseFormViewModel viewModel})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LeaseTextField(
    label: 'Note (facultatif)',
    placeholder: 'Conditions particulières, remarques',
    initial: viewModel.draft.note,
    maxLines: 4,
    maxLength: 5000,
    errorText: viewModel.errorOf('note'),
    onChanged: (text) => viewModel.draft.note = text,
  );
}

class const LeaseLightForm({
  super.key,
  required final LeaseFormViewModel viewModel,
  required final LeaseFormContext lists,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.lg,
    children: [
      _PaymentMethod(viewModel: viewModel),
      if (lists.customFields.isNotEmpty)
        _Custom(viewModel: viewModel, lists: lists),
      _Note(viewModel: viewModel),
    ],
  );
}
