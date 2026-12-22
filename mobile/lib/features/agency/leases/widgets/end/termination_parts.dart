import 'package:flutter/material.dart';

import '../../../kit/kit_style.dart';
import '../../models/lease_end_context.dart';
import 'end_icons.dart';

abstract final class TerminationTexts() {
  static const reasons = [
    'Congé donné par le locataire',
    'Congé donné par le bailleur',
    'Résiliation amiable',
    'Non-paiement des loyers',
    'Fin de terme contractuelle',
    'Cas de force majeure',
  ];

  static const amicableIndex = 2;
  static const nonPaymentIndex = 3;

  static const tenantNoticeReasons = [
    'Mutation professionnelle',
    'Perte d’emploi',
    'Raison de santé',
    'Autre motif',
  ];

  static const landlordNoticeReasons = [
    'Reprise pour habiter',
    'Vente du logement',
    'Motif légitime et sérieux',
    'Fin de terme (non-renouvellement)',
  ];

  static const truceNote =
      'Trêve hivernale du 1er novembre au 31 mars : toute procédure '
      'd’expulsion est suspendue, sauf exceptions légales.';

  static const winterConfirm =
      'Je confirme poursuivre malgré la trêve hivernale';

  static const winterRequired =
      'Confirmez la poursuite malgré la trêve hivernale.';
}

/// Contrôles préalables à la résiliation (.ck) : pastille ✓ ou ✗, libellé et
/// détail, un filet au-dessus de chaque ligne.
class const TerminationChecks({super.key, required final List<EndCheck> checks})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final check in checks)
        Semantics(
          container: true,
          label:
              '${check.label} : ${check.ok ? 'validé' : 'non validé'}. '
              '${check.detail}',
          excludeSemantics: true,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: KitColors.line)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10,
                children: [
                  Icon(
                    check.ok ? EndIcons.done : EndIcons.refused,
                    size: 20,
                    color: check.ok ? KitColors.okDark : KitColors.error,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          check.label,
                          style: KitText.title.copyWith(
                            fontSize: 13,
                            height: 20 / 13,
                          ),
                        ),
                        Text(check.detail, style: KitText.tiny),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
    ],
  );
}

/// Cellule de date d'une paire de champs : valeur et pictogramme calendrier.
class const EndDateCell({
  super.key,
  required final String label,
  required final String? value,
  required final String placeholder,
  required final VoidCallback onTap,
  final bool invalid = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final filled = value != null && value!.isNotEmpty;
    return Semantics(
      button: true,
      label: label,
      value: filled ? value : placeholder,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Row(
          spacing: 6,
          children: [
            Expanded(
              child: Text(
                filled ? value! : placeholder,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: KitText.body.copyWith(
                  fontSize: 14,
                  color: invalid
                      ? KitColors.error
                      : filled
                      ? KitColors.text
                      : KitColors.muted,
                ),
              ),
            ),
            const Icon(EndIcons.calendar, size: 16, color: KitColors.text),
          ],
        ),
      ),
    );
  }
}
