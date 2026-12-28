import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';
import '../../models/pro_enums.dart';
import '../../models/pro_field.dart';
import '../../viewmodels/pro_wizard_viewmodel.dart';
import 'field_block.dart';
import 'wizard_controllers.dart';

/// Étape 2 : type de demandeur, nom, e-mail et secteur d'activité.
class const AgencyStep({
  super.key,
  required final ProWizardViewModel viewModel,
  required final WizardControllers controllers,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final draft = viewModel.draft;
    return PlancheFieldGroup(
      children: [
        FieldBlock(
          label: 'Vous êtes',
          isRequired: true,
          child: PlancheSegments<ProKind>(
            label: 'Vous êtes',
            options: [for (final kind in ProKind.values) (kind, kind.label)],
            selected: draft.kind,
            onSelected: viewModel.setKind,
          ),
        ),
        PlancheField(
          label: 'Nom de l’agence',
          placeholder: 'Ex. SK Real Estate',
          controller: controllers.name,
          isRequired: true,
          error: viewModel.errorOf(ProField.name),
          maxLength: 160,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          onChanged: (value) =>
              viewModel.edit(() => draft.name = value, field: ProField.name),
        ),
        PlancheField(
          label: 'E-mail de l’agence',
          placeholder: 'contact@votre-agence.fr',
          controller: controllers.email,
          isRequired: true,
          error: viewModel.errorOf(ProField.email),
          maxLength: 120,
          autocorrect: false,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          textInputAction: TextInputAction.next,
          onChanged: (value) =>
              viewModel.edit(() => draft.email = value, field: ProField.email),
        ),
        PlancheSelectField<ProSector>(
          label: 'Secteur d’activité',
          placeholder: 'Choisir un secteur',
          isRequired: true,
          selected: draft.sector,
          onSelected: viewModel.setSector,
          options: [
            for (final sector in ProSector.values)
              PlancheOption(
                value: sector,
                label: sector.label,
                icon: sector.icon,
              ),
          ],
        ),
        if (draft.sector == ProSector.other)
          PlancheField(
            label: 'Précisez votre secteur',
            placeholder: 'Ex. Syndic de copropriété',
            controller: controllers.sectorOther,
            isRequired: true,
            error: viewModel.errorOf(ProField.sectorOther),
            maxLength: 120,
            textInputAction: TextInputAction.done,
            onChanged: (value) => viewModel.edit(
              () => draft.sectorOther = value,
              field: ProField.sectorOther,
            ),
          ),
      ],
    );
  }
}
