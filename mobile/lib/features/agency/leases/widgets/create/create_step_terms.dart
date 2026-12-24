import 'package:flutter/material.dart';

import '../../../kit/kit_controls.dart';
import '../../../kit/kit_fields.dart';
import '../../models/lease_create_form.dart';
import '../../models/lease_enums.dart';
import '../../models/lease_regime_text.dart';
import '../../viewmodels/lease_create_viewmodel.dart';
import '../list/lease_choice_chip.dart';
import 'create_atoms.dart';

class const CreateStepTerms({
  super.key,
  required final LeaseCreateViewModel viewModel,
  required final bool tried,
  required final VoidCallback onPickDate,
}) extends StatelessWidget {
  static const methods = [
    (PaymentMethod.transfer, 'Virement'),
    (PaymentMethod.directDebit, 'Prélèvement'),
    (PaymentMethod.card, 'Carte'),
    (PaymentMethod.cheque, 'Chèque'),
    (PaymentMethod.cash, 'Espèces'),
  ];

  @override
  Widget build(BuildContext context) {
    final form = viewModel.form;
    final currency = form.currency == 'EUR' ? '€' : form.currency;
    final months = form.durationMonths;
    final rentInvalid =
        tried && (form.rentMinor <= 0 || _unreadable(form.rent, form));
    final durationInvalid = tried && (months == null || months < 1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        KitFieldGroup(
          children: [
            KitFieldPair(
              leftLabel: 'Prise d’effet',
              leftRequired: true,
              left: KitPickField(
                value: form.startsOn == null
                    ? null
                    : formatLeaseDay(form.startsOn!),
                placeholder: 'jj/mm/aaaa',
                trailing: CreateIcons.calendar,
                semanticLabel: 'Prise d’effet',
                invalid: tried && form.startsOn == null,
                onTap: onPickDate,
              ),
              rightLabel: 'Durée',
              rightRequired: true,
              right: CreateTextField(
                value: form.duration,
                hint: '36',
                semanticLabel: 'Durée en mois',
                invalid: durationInvalid,
                keyboardType: TextInputType.number,
                inputFormatters: CreateTextField.digits,
                suffix: const CreateSuffix('mois'),
                onChanged: (v) => viewModel.edit((f) => f.duration = v),
              ),
            ),
            KitFieldPair(
              leftLabel: 'Loyer mensuel',
              leftRequired: true,
              left: CreateTextField(
                value: form.rent,
                hint: '0,00',
                semanticLabel: 'Loyer mensuel',
                invalid: rentInvalid,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: CreateTextField.money,
                suffix: CreateSuffix(currency),
                onChanged: (v) => viewModel.edit((f) => f.rent = v),
              ),
              rightLabel: 'Provision charges',
              right: CreateTextField(
                value: form.charges,
                hint: '0,00',
                semanticLabel: 'Provision pour charges',
                invalid: _unreadable(form.charges, form),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: CreateTextField.money,
                suffix: CreateSuffix(currency),
                onChanged: (v) => viewModel.edit((f) => f.charges = v),
              ),
            ),
            if (form.details) _deposit(currency),
          ],
        ),
        KitFieldGroup(
          children: [
            KitFieldRow(
              label: 'Loyer dû avant le',
              required: true,
              error: form.dueDayOutOfRange || (tried && !form.dueDayValid)
                  ? LeaseCreateForm.dueDayMessage
                  : null,
              child: CreateTextField(
                value: form.dueDay,
                hint: '5',
                semanticLabel: 'Jour d’échéance',
                invalid: form.dueDayOutOfRange || (tried && !form.dueDayValid),
                keyboardType: TextInputType.number,
                inputFormatters: CreateTextField.digits,
                suffix: const CreateSuffix('du mois'),
                onChanged: (v) => viewModel.edit((f) => f.dueDay = v),
              ),
            ),
            KitFieldColumn(
              label: 'Facturation',
              child: KitSegments<BillingTiming>(
                label: 'Facturation',
                options: const [
                  (BillingTiming.advance, 'À échoir'),
                  (BillingTiming.arrears, 'Terme échu'),
                ],
                selected: form.billing,
                onSelected: (v) => viewModel.edit((f) => f.billing = v),
              ),
            ),
            KitFieldColumn(
              label: 'Périodicité',
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final option in Periodicity.values)
                    IntrinsicWidth(
                      child: LeaseChoiceChip(
                        label: option.label,
                        selected: form.periodicity == option,
                        onTap: () =>
                            viewModel.edit((f) => f.periodicity = option),
                      ),
                    ),
                ],
              ),
            ),
            KitFieldColumn(
              label: 'Mode de paiement',
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final option in CreateStepTerms.methods)
                    IntrinsicWidth(
                      child: LeaseChoiceChip(
                        label: option.$2,
                        selected: form.payment == option.$1,
                        onTap: () =>
                            viewModel.edit((f) => f.payment = option.$1),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: KitSwitchRow(
                title: 'Reconduction tacite',
                subtitle: form.tacitLocked
                    ? 'Non renouvelable pour ${form.regime!.indefinite}'
                    : form.tacit
                    ? 'Reconduit à l’échéance, sauf congé'
                    : 'Pas de reconduction automatique',
                value: form.tacit && !form.tacitLocked,
                onChanged: form.tacitLocked
                    ? null
                    : (v) => viewModel.edit((f) => f.tacit = v),
              ),
            ),
            if (form.details)
              KitFieldColumn(
                label: 'Note interne',
                child: CreateTextField(
                  value: form.note,
                  hint: 'Conditions particulières',
                  semanticLabel: 'Note interne',
                  maxLines: 3,
                  maxLength: 2000,
                  capitalization: TextCapitalization.sentences,
                  onChanged: (v) => viewModel.edit((f) => f.note = v),
                ),
              ),
          ],
        ),
      ],
    );
  }

  bool _unreadable(String text, LeaseCreateForm form) =>
      text.trim().isNotEmpty && form.minor(text) == null;

  Widget _deposit(String currency) {
    final form = viewModel.form;
    return KitFieldRow(
      label: 'Dépôt de garantie',
      error: form.depositError,
      help: form.depositCapText,
      child: CreateTextField(
        value: form.deposit,
        hint: '0,00',
        semanticLabel: 'Dépôt de garantie',
        invalid: form.depositError != null,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: CreateTextField.money,
        suffix: CreateSuffix(currency),
        onChanged: (v) => viewModel.edit((f) => f.deposit = v),
      ),
    );
  }
}
