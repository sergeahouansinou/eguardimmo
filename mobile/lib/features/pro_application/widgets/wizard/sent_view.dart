import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';

/// Écran final « Demande envoyée » : l'envoi est fait, le suivi se poursuit
/// sur l'écran de demande.
class const SentView({super.key, required final VoidCallback onFollow})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        children: [
          const PlancheEmpty(
            icon: PlancheIcons.checkmarkCircle,
            title: 'Demande envoyée',
            message: 'Nous vérifions votre dossier. Vous serez prévenu dès sa validation.',
          ),
          PlancheButton(label: 'Suivre ma demande', onPressed: onFollow),
        ],
      ),
    );
  }
}
