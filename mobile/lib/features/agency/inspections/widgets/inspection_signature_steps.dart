import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../shared/planche/planche.dart';
import '../models/inspection.dart';
import '../models/inspection_detail.dart';
import '../viewmodels/inspection_signature_viewmodel.dart';
import 'signature_pad.dart';
import 'signature_pad_frame.dart';

const _stepTitle = TextStyle(
  fontSize: 16,
  height: 22 / 16,
  fontWeight: FontWeight.w600,
  color: PlancheColors.text,
);

/// Étape 1 : le client présent, avec sa pièce d'identité facultative.
class const SignatureInfoStep({
  super.key,
  required final InspectionSignatureViewModel viewModel,
  required final TextEditingController firstName,
  required final TextEditingController lastName,
  required final TextEditingController email,
  required final VoidCallback onIdentity,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: PlancheLayout.gap,
    children: [
      const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Informations du client', style: _stepTitle),
          Text(
            'Renseignez le client présent pour l’état des lieux.',
            style: PlancheText.t2,
          ),
        ],
      ),
      PlancheFieldGroup(
        children: [
          PlancheField(
            label: 'Prénom',
            required: true,
            child: PlancheTextInput(
              controller: firstName,
              semanticLabel: 'Prénom',
              maxLength: 100,
              invalid: viewModel.firstNameBad,
              onChanged: viewModel.setFirstName,
            ),
          ),
          PlancheField(
            label: 'Nom',
            required: true,
            child: PlancheTextInput(
              controller: lastName,
              semanticLabel: 'Nom',
              maxLength: 100,
              invalid: viewModel.lastNameBad,
              onChanged: viewModel.setLastName,
            ),
          ),
          PlancheField(
            label: 'Adresse e-mail',
            required: true,
            hint: viewModel.emailBad
                ? null
                : InspectionSignatureViewModel.emailHelp,
            error: viewModel.emailBad
                ? InspectionSignatureViewModel.emailInvalid
                : null,
            child: PlancheTextInput(
              controller: email,
              hint: 'client@exemple.fr',
              semanticLabel: 'Adresse e-mail',
              keyboardType: TextInputType.emailAddress,
              maxLength: 190,
              invalid: viewModel.emailBad,
              onChanged: viewModel.setEmail,
            ),
          ),
        ],
      ),
      const PlancheSectionHeader(title: 'Pièce d’identité (facultatif)'),
      PlancheDropZone(
        label: viewModel.identity == null
            ? 'Ajouter une photo de la carte d’identité'
            : 'Pièce d’identité jointe · toucher pour retirer',
        icon: viewModel.identity == null
            ? PlancheIcons.camera
            : PlancheIcons.checkCircleFill,
        height: 96,
        onTap: onIdentity,
      ),
    ],
  );
}

/// Étapes 2 et 3 : le pavé de signature de l'inspecteur puis du client.
class const SignaturePadStep({
  super.key,
  required final InspectionSignatureViewModel viewModel,
  required final InspectionDetail detail,
  required final SignaturePadController controller,
  required final DateTime now,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final inspector = viewModel.step == SignatureStep.inspector;
    final inspection = detail.inspection;
    final signer = inspector ? viewModel.agentName : viewModel.clientName;
    final unit = detail.context?.unitReference;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: PlancheLayout.gap,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    inspector
                        ? 'Signature de l’inspecteur'
                        : 'Signature du client',
                    style: _stepTitle,
                  ),
                  Text(
                    '$signer doit signer dans la zone ci-dessous',
                    style: PlancheText.t2,
                  ),
                ],
              ),
            ),
            ListenableBuilder(
              listenable: controller,
              builder: (_, _) => PlancheTextButton(
                label: 'Effacer',
                color: controller.hasDrawn
                    ? PlancheColors.error
                    : PlancheColors.placeholder,
                onPressed: controller.hasDrawn ? controller.clear : null,
              ),
            ),
          ],
        ),
        SignaturePadFrame(controller: controller),
        Column(
          children: [
            PlancheKvr(
              label: 'Document',
              value:
                  'État des lieux ${inspection.kind == InspectionKind.entry ? 'd’entrée' : 'de sortie'} ${inspection.reference}',
            ),
            PlancheKvr(
              label: 'Logement',
              value: unit == null ? detail.title : '${detail.title} · $unit',
            ),
            PlancheKvr(
              label: 'Horodatage',
              value: Formatters.dateTime(now),
              divider: false,
            ),
          ],
        ),
        const PlancheNote(
          text:
              'La signature est apposée sur le rapport PDF avec le nom, la '
              'qualité et la date du signataire.',
          icon: PlancheIcons.info,
        ),
      ],
    );
  }
}

/// Étape finale : état enregistré, signataires et publication au locataire.
class const SignatureDoneStep({
  super.key,
  required final InspectionDetail detail,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final inspection = detail.inspection;
    final published = inspection.isPublished;
    final tenant = detail.context?.tenantNames.firstOrNull ?? 'Le locataire';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: PlancheLayout.gap,
      children: [
        const PlancheEmpty(
          title: 'État des lieux enregistré',
          message: 'Le rapport PDF a été généré avec les signatures.',
          icon: PlancheIcons.sealFill,
          tone: PlancheTone.ok,
        ),
        PlancheCard(
          boxed: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Signataires', style: PlancheText.t3),
              for (var i = 0; i < inspection.signatories.length; i++)
                PlancheKvr(
                  label:
                      '${inspection.signatories[i].name} · ${inspection.signatories[i].capacity}',
                  value: inspection.signatories[i].refused
                      ? 'A refusé de signer'
                      : Formatters.dateLong(inspection.signatories[i].date),
                  valueColor: inspection.signatories[i].refused
                      ? PlancheColors.error
                      : null,
                  divider: i < inspection.signatories.length - 1,
                ),
            ],
          ),
        ),
        PlancheCard(
          boxed: true,
          child: Row(
            spacing: 10,
            children: [
              PlancheIco(
                icon: published
                    ? PlancheIcons.checkCircleFill
                    : PlancheIcons.eyeOff,
                tone: published ? PlancheTone.info : PlancheTone.neutral,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      published ? 'Publié au locataire' : 'Non publié',
                      style: PlancheText.t1.copyWith(fontSize: 13),
                    ),
                    Text(
                      published
                          ? '$tenant a été notifié et peut ajouter des remarques.'
                          : 'Le locataire ne voit pas encore le document.',
                      style: PlancheText.t3,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
