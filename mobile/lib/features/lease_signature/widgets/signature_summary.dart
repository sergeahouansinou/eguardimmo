import 'package:flutter/material.dart';

import '../../../core/theme/brightness.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/planche/planche.dart';
import '../models/lease_signature.dart';

/// Carte titre : vignette, titre du bail, adresse et statut « À signer ».
class const SignatureTitleCard({super.key, required final LeaseFacts facts})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final address = facts.address;
    return PlancheCard(
      child: Row(
        spacing: 12,
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: LinearGradient(
                begin: const Alignment(-.3, -1),
                end: const Alignment(.3, 1),
                colors: [
                  EgBrightness.pick(
                    const Color(0xFFEDF5F7),
                    EgTokens.darkActionSubtle,
                  ),
                  EgBrightness.pick(
                    const Color(0xFFDCE9ED),
                    EgTokens.darkBorderDefault,
                  ),
                ],
              ),
            ),
            child: ExcludeSemantics(
              child: Icon(
                PlancheIcons.house,
                size: 26,
                color: PlancheColors.accent.withValues(alpha: .75),
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(facts.title, style: PlancheText.t1),
                if (address != null) Text(address, style: PlancheText.t2),
              ],
            ),
          ),
          const PlancheBadge(label: 'À signer', tone: PlancheTone.warning),
        ],
      ),
    );
  }
}

/// Carte des faits du bail : tout vient du serveur, rien n'est recalculé ici.
class const SignatureFactsCard({super.key, required final LeaseFacts facts})
    extends StatelessWidget {
  static String duration(LeaseFacts facts) {
    final months = '${facts.durationMonths} mois';
    return facts.tacitRenewal ? '$months · reconduction tacite' : months;
  }

  @override
  Widget build(BuildContext context) {
    final rent = facts.rent;
    final deposit = facts.deposit;
    return PlancheCard(
      child: PlancheKeyValueList(
        rows: [
          PlancheKeyValue(label: 'Bailleur', value: facts.landlordName),
          PlancheKeyValue(label: 'Locataire', value: facts.tenantName),
          PlancheKeyValue(
            label: 'Début du bail',
            value: Formatters.dateLong(facts.startsOn),
          ),
          PlancheKeyValue(label: 'Durée', value: duration(facts)),
          if (rent != null)
            PlancheKeyValue(
              label: 'Loyer hors charges',
              value: '${rent.text} / mois',
            ),
          if (deposit != null)
            PlancheKeyValue(label: 'Dépôt de garantie', value: deposit.text),
        ],
      ),
    );
  }
}
