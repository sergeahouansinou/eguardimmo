import 'package:flutter/material.dart';

import '../../../../core/state/load_state.dart';
import '../../org_ui/ag_badge.dart';
import '../../org_ui/ag_buttons.dart';
import '../../org_ui/ag_icon_chip.dart';
import '../../org_ui/ag_reg.dart';
import '../../org_ui/ag_style.dart';
import '../models/billing_identity.dart';
import '../models/billing_subscription.dart';

/// Section « Paiement et facturation » : moyen de paiement, identité légale
/// facturée, résiliation ou reprise de l'abonnement.
class const BillingCard({
  super.key,
  required final BillingSubscription subscription,
  required final LoadState<BillingIdentity?> identity,
  required final bool canManage,
  required final bool busy,
  required final VoidCallback onPayment,
  required final VoidCallback onRetryIdentity,
  required final VoidCallback onEditIdentity,
  required final VoidCallback onCancel,
  required final VoidCallback onResume,
}) extends StatelessWidget {
  static const _cardIcon = IconData(0xf617, fontFamily: 'AuthIcons');

  @override
  Widget build(BuildContext context) {
    final hasAccount = subscription.hasBillingAccount;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AgLayout.gap,
      children: [
        AgCard(
          framed: true,
          gap: 8,
          children: [
            Row(
              spacing: 10,
              children: [
                AgIconChip(
                  icon: _cardIcon,
                  tone: hasAccount ? AgTone.info : AgTone.warn,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Moyen de paiement',
                        style: TextStyle(
                          fontSize: 13,
                          height: 18 / 13,
                          fontWeight: FontWeight.w600,
                          color: AgC.text,
                        ),
                      ),
                      Text(
                        hasAccount
                            ? 'Géré depuis le portail de paiement sécurisé'
                            : 'Aucun moyen de paiement enregistré',
                        style: AgText.caption,
                      ),
                    ],
                  ),
                ),
                if (canManage)
                  Flexible(
                    flex: 0,
                    child: AgTextButton(
                      label: hasAccount ? 'Gérer' : 'Ajouter',
                      onPressed: busy ? null : onPayment,
                    ),
                  ),
              ],
            ),
            const AgRule(),
            ..._identity(),
            if (canManage)
              Align(
                alignment: Alignment.centerLeft,
                child: AgTextButton(
                  label: 'Modifier l’identité légale',
                  icon: AgIcons.chevronRight,
                  onPressed: onEditIdentity,
                ),
              ),
          ],
        ),
        if (canManage && subscription.canResume)
          AgTextButton(
            label: 'Reprendre l’abonnement',
            expanded: true,
            onPressed: busy ? null : onResume,
          ),
        if (canManage && subscription.canCancel)
          AgTextButton(
            label: 'Résilier en fin de période',
            expanded: true,
            danger: true,
            onPressed: busy ? null : onCancel,
          ),
      ],
    );
  }

  List<Widget> _identity() => switch (identity) {
    Loaded<BillingIdentity?>(:final data?) => [
      AgKv(label: 'Société', value: data.legalName),
      AgKv(label: 'N° de TVA', value: data.vatNumber ?? 'Non renseigné'),
      AgKv(
        label: 'E-mail de facturation',
        value: data.contactEmail ?? 'Non renseigné',
        ruled: false,
      ),
    ],
    Loaded<BillingIdentity?>() => [
      const AgNote(
        text:
            'Aucune identité légale enregistrée : elle figure sur vos '
            'factures eGuardImmo.',
      ),
    ],
    Failed<BillingIdentity?>() => [
      const AgNote(
        icon: AgIcons.warning,
        color: AgC.error,
        text: 'L’identité légale n’a pas pu être chargée.',
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: AgTextButton(label: 'Réessayer', onPressed: onRetryIdentity),
      ),
    ],
    _ => [const AgNote(text: 'Chargement de l’identité légale…')],
  };
}
