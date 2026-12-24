import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';
import '../../models/pro_enums.dart';
import '../../models/pro_field.dart';
import '../../utils/pro_validation.dart';
import '../../viewmodels/pro_wizard_viewmodel.dart';

/// Étape 5 : récapitulatif, certification et rappel du délai de réponse.
class const ReviewStep({super.key, required final ProWizardViewModel viewModel})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final draft = viewModel.draft;
    final termsError = viewModel.errorOf(ProField.terms);
    final national = ProValidation.nationalPhone(draft.phone);
    String text(String value) => value.trim().isEmpty ? '—' : value.trim();
    PlancheKeyValue documentRow(
      String label,
      ProDocument document,
      String no,
    ) => PlancheKeyValue(
      label: label,
      value: draft.has(document)
          ? (no == 'Non fourni' ? 'Ajouté' : 'Ajoutée')
          : no,
      tone: no == 'Non fourni' ? null : PlancheTone.danger,
    );
    final rows = [
      PlancheKeyValue(
        label: 'Titulaire',
        value: text('${draft.firstName.trim()} ${draft.lastName.trim()}'),
      ),
      PlancheKeyValue(label: 'Type', value: draft.kind.label),
      PlancheKeyValue(label: 'Nom', value: text(draft.name)),
      PlancheKeyValue(
        label: 'Secteur',
        value: draft.sector == ProSector.other
            ? text(draft.sectorOther)
            : draft.sector.label,
      ),
      PlancheKeyValue(
        label: 'SIREN',
        value: text(ProValidation.formatSiren(draft.siren)),
      ),
      PlancheKeyValue(
        label: 'Téléphone',
        value: national == null
            ? '—'
            : '+33 ${ProValidation.formatNational(national)}',
      ),
      PlancheKeyValue(label: 'E-mail', value: text(draft.email)),
      PlancheKeyValue(
        label: 'Adresse',
        value:
            '${draft.addressLine.trim()}, ${draft.postalCode.trim()} ${draft.city.trim()}',
      ),
      PlancheKeyValue(label: 'TVA', value: draft.vatRegime.label),
      documentRow('Pièce d’identité', ProDocument.identity, 'Manquante'),
      documentRow('Logo', ProDocument.logo, 'Manquant'),
      documentRow(
        'Document d’existence',
        ProDocument.registration,
        'Non fourni',
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: PlancheLayout.gap,
      children: [
        PlancheCard(child: PlancheKeyValueList(rows: rows)),
        _TermsRow(accepted: draft.accepted, onChanged: viewModel.setAccepted),
        if (termsError != null)
          Semantics(
            liveRegion: true,
            child: Text(termsError, style: PlancheText.error),
          ),
        const PlancheNote(
          text: 'Notre équipe revient vers vous sous 24 à 48 h par e-mail et notification. Un essai gratuit de 15 jours démarre à l’activation.',
          icon: PlancheIcons.infoCircle,
        ),
      ],
    );
  }
}

class const _TermsRow({
  required final bool accepted,
  required final ValueChanged<bool> onChanged,
}) extends StatelessWidget {
  static const label =
      'Je certifie l’exactitude de ces informations et j’accepte les conditions d’utilisation Pro.';

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        PlancheCheck(value: accepted, onChanged: onChanged, label: label),
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onChanged(!accepted),
            child: Padding(
              padding: const EdgeInsets.only(top: 3),
              child: ExcludeSemantics(
                child: Text(
                  label,
                  style: PlancheText.t2.copyWith(color: PlancheColors.text),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
