import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/widgets/planche/planche.dart';
import '../../models/pro_field.dart';
import '../../viewmodels/pro_wizard_viewmodel.dart';
import 'field_block.dart';
import 'pair_field.dart';
import 'wizard_controllers.dart';

/// Étape 3 : identité légale et coordonnées (France, SIREN, SIRET, téléphone,
/// adresse).
class const ContactStep({
  super.key,
  required final ProWizardViewModel viewModel,
  required final WizardControllers controllers,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final draft = viewModel.draft;
    final addressError =
        viewModel.errorOf(ProField.addressLine) ??
        viewModel.errorOf(ProField.postalCode) ??
        viewModel.errorOf(ProField.city);
    return PlancheFieldGroup(
      children: [
        const _Country(),
        PlancheField(
          label: 'Numéro SIREN',
          placeholder: '9 chiffres',
          controller: controllers.siren,
          isRequired: true,
          error: viewModel.errorOf(ProField.siren),
          maxLength: 11,
          keyboardType: TextInputType.number,
          inputFormatters: [_digitsAndSpaces],
          textInputAction: TextInputAction.next,
          onChanged: (value) =>
              viewModel.edit(() => draft.siren = value, field: ProField.siren),
        ),
        PlancheField(
          label: 'Numéro SIRET (facultatif)',
          placeholder: '14 chiffres',
          controller: controllers.siret,
          error: viewModel.errorOf(ProField.siret),
          maxLength: 17,
          keyboardType: TextInputType.number,
          inputFormatters: [_digitsAndSpaces],
          textInputAction: TextInputAction.next,
          onChanged: (value) =>
              viewModel.edit(() => draft.siret = value, field: ProField.siret),
        ),
        PlancheField(
          label: 'Téléphone (+33)',
          placeholder: '6 12 34 56 78',
          controller: controllers.phone,
          isRequired: true,
          error: viewModel.errorOf(ProField.phone),
          maxLength: 20,
          keyboardType: TextInputType.phone,
          autofillHints: const [AutofillHints.telephoneNumberNational],
          textInputAction: TextInputAction.next,
          onChanged: (value) =>
              viewModel.edit(() => draft.phone = value, field: ProField.phone),
        ),
        PlancheField(
          label: 'Adresse',
          placeholder: '12 rue de la République',
          controller: controllers.addressLine,
          isRequired: true,
          maxLength: 200,
          autofillHints: const [AutofillHints.streetAddressLine1],
          textInputAction: TextInputAction.next,
          onChanged: (value) => viewModel.edit(
            () => draft.addressLine = value,
            field: ProField.addressLine,
          ),
        ),
        PairField(
          left: PairCell(
            label: 'Code postal',
            placeholder: '94450',
            controller: controllers.postalCode,
            isRequired: true,
            invalid: viewModel.errorOf(ProField.postalCode) != null,
            maxLength: 5,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            autofillHints: const [AutofillHints.postalCode],
            onChanged: (value) => viewModel.edit(
              () => draft.postalCode = value,
              field: ProField.postalCode,
            ),
          ),
          right: PairCell(
            label: 'Ville',
            placeholder: 'Limeil-Brévannes',
            controller: controllers.city,
            isRequired: true,
            invalid: viewModel.errorOf(ProField.city) != null,
            maxLength: 120,
            textCapitalization: TextCapitalization.words,
            autofillHints: const [AutofillHints.addressCity],
            onChanged: (value) =>
                viewModel.edit(() => draft.city = value, field: ProField.city),
          ),
        ),
        if (addressError != null) GroupError(message: addressError),
      ],
    );
  }

  static final _digitsAndSpaces = FilteringTextInputFormatter.allow(
    RegExp(r'[0-9 ]'),
  );
}

class const _Country() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final stacked =
        MediaQuery.textScalerOf(context).scale(1) > 1.3 ||
        MediaQuery.sizeOf(context).width < 360;
    final value = Container(
      constraints: const BoxConstraints(minHeight: 40),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: PlancheColors.surface,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Row(
        spacing: 8,
        children: [
          ExcludeSemantics(
            child: Icon(
              PlancheIcons.globe,
              size: 18,
              color: PlancheColors.muted,
            ),
          ),
          Flexible(child: Text('France', style: PlancheText.body)),
        ],
      ),
    );
    return Semantics(
      container: true,
      label: 'Pays : France',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: stacked
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 6,
                children: [
                  const BlockLabel(label: 'Pays'),
                  value,
                ],
              )
            : Row(
                spacing: 8,
                children: [
                  const SizedBox(width: 122, child: BlockLabel(label: 'Pays')),
                  Expanded(child: value),
                ],
              ),
      ),
    );
  }
}
