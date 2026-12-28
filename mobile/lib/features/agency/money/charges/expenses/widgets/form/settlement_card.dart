import 'package:flutter/material.dart';

import '../../../../../../../core/utils/formatters.dart';
import '../../../../widgets/choice_select.dart';
import '../../../common/models/charges_enums.dart';
import '../../models/expense_draft.dart';
import '../../viewmodels/expense_form_controller.dart';
import '../expense_icons.dart';
import '../expense_text.dart';
import '../proof_tiles.dart';
import 'fieldset.dart';

/// Règlement et justificatif. Le justificatif s'affiche dès qu'il est exigé,
/// sinon avec les détails.
class const SettlementCard({
  super.key,
  required final ExpenseFormController form,
  required final ExpenseDraftErrors errors,
  required final VoidCallback onAddProof,
}) extends StatelessWidget {
  static const approvalNote =
      'Au-delà du seuil fixé par l’agence, une seconde validation est '
      'requise sur les fonds du mandant : la dépense reste alors en attente.';

  @override
  Widget build(BuildContext context) {
    final draft = form.draft;
    final showProof =
        form.detailsOpen || form.proofRequired || form.proofError != null;
    final document = draft.document;
    return ExpenseFieldset(
      children: [
        if (!draft.isStatement)
          FieldStack(
            label: 'Mode de règlement',
            required: true,
            bleed: true,
            error: errors.settlement,
            child: ChoiceSelect<ExpenseSettlement>(
              label: 'Mode de règlement',
              value: draft.settlement,
              onChanged: (value) => form.edit((d) => d.settlement = value),
              options: [
                for (final settlement in form.settlements)
                  (settlement, ExpenseText.settlement(settlement)),
              ],
            ),
          ),
        if (draft.settlement == ExpenseSettlement.trust && !draft.isStatement)
          const FieldNote(
            text: approvalNote,
            icon: ExpenseIcons.caution,
            warning: true,
          ),
        if (showProof)
          FieldStack(
            label: 'Justificatif',
            required: form.proofRequired,
            hint: 'PDF ou image, 10 Mo maximum.',
            error: errors.document ?? form.proofError,
            child: document == null
                ? ProofAddButton(
                    label: 'Joindre un justificatif',
                    onPressed: onAddProof,
                  )
                : ProofFileTile(
                    icon: ExpenseIcons.attach,
                    title: document.label,
                    subtitle: Formatters.fileSize(document.bytes.length),
                    removeTooltip: 'Retirer le justificatif',
                    onRemove: form.removeProof,
                  ),
          ),
      ],
    );
  }
}
