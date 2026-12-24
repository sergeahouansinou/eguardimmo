import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';
import '../../models/pro_enums.dart';
import '../../models/pro_field.dart';
import '../../viewmodels/pro_wizard_viewmodel.dart';
import 'document_tile.dart';
import 'field_block.dart';
import 'wizard_controllers.dart';

/// Étape 4 : logo (obligatoire), document d'existence, carte professionnelle
/// et régime de TVA.
class const ReinforceStep({
  super.key,
  required final ProWizardViewModel viewModel,
  required final WizardControllers controllers,
  required final void Function(ProDocument document) onPick,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final draft = viewModel.draft;
    final logoError = viewModel.errorOf(ProField.logo);
    final registrationError = viewModel.errorOf(ProField.registration);
    return PlancheFieldGroup(
      children: [
        FieldBlock(
          label: 'Logo de l’agence',
          isRequired: true,
          error: logoError,
          child: DocumentTile(
            icon: PlancheIcons.photo,
            title: 'Ajouter le logo',
            hint: 'Image carrée idéalement',
            filled: draft.has(ProDocument.logo),
            invalid: logoError != null,
            onTap: () => onPick(ProDocument.logo),
          ),
        ),
        FieldBlock(
          label: 'Document d’existence (facultatif)',
          error: registrationError,
          child: DocumentTile(
            icon: PlancheIcons.docText,
            title: 'Ajouter le document',
            hint: 'Kbis ou statuts (image ou PDF)',
            filled: draft.has(ProDocument.registration),
            invalid: registrationError != null,
            onTap: () => onPick(ProDocument.registration),
          ),
        ),
        PlancheField(
          label: 'Carte professionnelle (facultatif)',
          placeholder: 'N° de carte T',
          controller: controllers.card,
          error: viewModel.errorOf(ProField.card),
          maxLength: 60,
          textInputAction: TextInputAction.done,
          onChanged: (value) => viewModel.edit(
            () => draft.professionalCardNumber = value,
            field: ProField.card,
          ),
        ),
        FieldBlock(
          label: 'Régime de TVA',
          isRequired: true,
          child: PlancheSegments<VatRegime>(
            label: 'Régime de TVA',
            options: [
              for (final regime in VatRegime.values) (regime, regime.label),
            ],
            selected: draft.vatRegime,
            onSelected: viewModel.setVat,
          ),
        ),
      ],
    );
  }
}
