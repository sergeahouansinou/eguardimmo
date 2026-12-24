import 'package:flutter/material.dart';

import '../../org_ui/ag_buttons.dart';
import '../../org_ui/ag_reg.dart';
import '../../org_ui/ag_style.dart';

/// Messages d'écran : refus du serveur, double authentification absente,
/// attente de confirmation du paiement.
class const SubscriptionNotices({
  super.key,
  required final String? failure,
  required final bool needsTwoFactor,
  required final bool awaitingPayment,
  required final bool refreshing,
  required final VoidCallback onEnableTwoFactor,
  required final VoidCallback onRefresh,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final failure = this.failure;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        if (failure != null)
          Semantics(
            liveRegion: true,
            child: AgNote(
              icon: AgIcons.warning,
              color: AgC.error,
              text: failure,
            ),
          ),
        if (needsTwoFactor)
          AgTextButton(
            label: 'Activer la double authentification',
            expanded: true,
            onPressed: onEnableTwoFactor,
          ),
        if (awaitingPayment) ...[
          const AgNote(
            text:
                'En attente de confirmation du paiement. La formule change '
                'dès que le paiement est confirmé.',
          ),
          AgTextButton(
            label: 'Actualiser',
            expanded: true,
            onPressed: refreshing ? null : onRefresh,
          ),
        ],
      ],
    );
  }
}
