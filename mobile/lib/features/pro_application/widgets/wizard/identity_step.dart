import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';
import '../../models/pro_enums.dart';
import '../../models/pro_field.dart';
import '../../viewmodels/pro_wizard_viewmodel.dart';
import 'document_tile.dart';
import 'field_block.dart';
import 'pair_field.dart';
import 'wizard_controllers.dart';

/// Étape 1 : identité du demandeur, pièce d'identité et photo.
class const IdentityStep({
  super.key,
  required final ProWizardViewModel viewModel,
  required final WizardControllers controllers,
  required final void Function(ProDocument document) onPick,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final draft = viewModel.draft;
    final nameError =
        viewModel.errorOf(ProField.firstName) ??
        viewModel.errorOf(ProField.lastName);
    final identityError = viewModel.errorOf(ProField.identity);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: PlancheLayout.gap,
      children: [
        PlancheFieldGroup(
          children: [
            PairField(
              left: PairCell(
                label: 'Prénom',
                placeholder: 'Koffi',
                controller: controllers.firstName,
                isRequired: true,
                invalid: viewModel.errorOf(ProField.firstName) != null,
                maxLength: 60,
                textCapitalization: TextCapitalization.words,
                autofillHints: const [AutofillHints.givenName],
                onChanged: (value) => viewModel.edit(
                  () => draft.firstName = value,
                  field: ProField.firstName,
                ),
              ),
              right: PairCell(
                label: 'Nom',
                placeholder: 'Adjovi',
                controller: controllers.lastName,
                isRequired: true,
                invalid: viewModel.errorOf(ProField.lastName) != null,
                maxLength: 60,
                textCapitalization: TextCapitalization.words,
                autofillHints: const [AutofillHints.familyName],
                onChanged: (value) => viewModel.edit(
                  () => draft.lastName = value,
                  field: ProField.lastName,
                ),
              ),
            ),
            if (nameError != null) GroupError(message: nameError),
            FieldBlock(
              label: 'Pièce d’identité',
              isRequired: true,
              error: identityError,
              child: DocumentTile(
                icon: PlancheIcons.docPerson,
                title: 'Ajouter un fichier',
                hint: 'CNI, passeport, permis (image ou PDF)',
                filled: draft.has(ProDocument.identity),
                invalid: identityError != null,
                onTap: () => onPick(ProDocument.identity),
              ),
            ),
            FieldBlock(
              label: 'Photo d’identité (facultatif)',
              error: viewModel.errorOf(ProField.photo),
              child: DocumentTile(
                icon: PlancheIcons.camera,
                title: 'Ajouter une photo',
                hint: 'Une photo claire de vous, bien visible',
                filled: draft.has(ProDocument.photo),
                invalid: viewModel.errorOf(ProField.photo) != null,
                onTap: () => onPick(ProDocument.photo),
              ),
            ),
          ],
        ),
        const _SecurityNote(),
      ],
    );
  }
}

class const _SecurityNote() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0x141A6F84),
        borderRadius: BorderRadius.circular(5),
      ),
      child: const Padding(
        padding: EdgeInsets.all(8),
        child: PlancheNote(
          text: 'Vos documents sont chiffrés et ne servent qu’à la vérification de votre profil.',
          icon: PlancheIcons.lockFill,
          tone: PlancheTone.info,
        ),
      ),
    );
  }
}
