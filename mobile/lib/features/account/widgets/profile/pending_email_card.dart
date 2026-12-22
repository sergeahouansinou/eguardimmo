import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';

/// Carte `.card.bar` de la maquette 32 : changement d'adresse en attente.
class const PendingEmailCard({
  super.key,
  required final String email,
  required final VoidCallback onEnterCode,
  required final VoidCallback onCancel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          const Text('Changement d’adresse à confirmer', style: PlancheText.t1),
          Text(
            'Un code a été envoyé à $email. L’adresse actuelle reste active jusqu’à la confirmation.',
            style: PlancheText.t2,
          ),
          Wrap(
            spacing: 12,
            children: [
              PlancheTextButton(
                label: 'Saisir le code',
                onPressed: onEnterCode,
              ),
              PlancheTextButton(
                label: 'Annuler la demande',
                tone: PlancheTextTone.danger,
                onPressed: onCancel,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
