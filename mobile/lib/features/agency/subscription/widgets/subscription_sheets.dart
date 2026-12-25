import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../org_ui/ag_buttons.dart';
import '../../org_ui/ag_overlays.dart';
import '../../org_ui/ag_reg.dart';
import '../../org_ui/ag_style.dart';
import '../models/billing_catalog.dart';
import '../models/billing_subscription.dart';

/// Confirmation du choix de formule : le prix et l'effet sont annoncés avant
/// que la personne ne valide ; le serveur calcule le prorata.
Future<bool> showPlanConfirm(
  BuildContext context, {
  required BillingPlan plan,
  required BillingInterval interval,
  required Money? price,
  required bool firstPurchase,
  required DateTime? periodEnd,
}) async {
  final amount = price == null
      ? '—'
      : '${Formatters.money(price.amount, currency: price.currency)} HT';
  final note = firstPurchase
      ? 'Vous serez redirigé vers la page de paiement sécurisée pour régler '
            '$amount. La formule s’active à la confirmation du paiement.'
      : 'Le prorata de la période en cours'
            '${periodEnd == null ? '' : ' (jusqu’au ${Formatters.dateLong(periodEnd.toLocal())})'}'
            ' est calculé et facturé tout de suite.';
  final confirmed = await showAgSheet<bool>(
    context,
    builder: (context) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AgSheetTitle(title: 'Choisir la formule ${plan.name} ?'),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              AgKv(label: 'Formule', value: plan.name),
              AgKv(label: 'Périodicité', value: interval.label),
              AgKv(label: 'Montant HT', value: amount.replaceAll(' HT', '')),
              AgKv(
                label: 'Effet',
                value: firstPurchase
                    ? 'À la confirmation du paiement'
                    : 'Immédiat',
              ),
              AgNote(icon: AgIcons.warning, color: AgC.warn, text: note),
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: AgTextButton(
                      label: 'Annuler',
                      expanded: true,
                      onPressed: () => Navigator.of(context).pop(false),
                    ),
                  ),
                  Expanded(
                    child: AgButton(
                      label: 'Confirmer',
                      onPressed: () => Navigator.of(context).pop(true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

enum PaymentMethodChoice() {
  card,
  sepa,
}

/// Choix du type de moyen de paiement avant la redirection vers le
/// prestataire : le portail propose carte et prélèvement SEPA.
Future<PaymentMethodChoice?> showPaymentMethodSheet(
  BuildContext context, {
  required bool replacing,
}) => showAgSheet<PaymentMethodChoice>(
  context,
  builder: (context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AgSheetTitle(
        title: replacing
            ? 'Changer de moyen de paiement'
            : 'Ajouter un moyen de paiement',
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
        child: Text(
          'Vous serez redirigé vers notre prestataire de paiement sécurisé.',
          style: AgText.caption,
        ),
      ),
      AgSheetOption(
        label: 'Carte bancaire',
        icon: const IconData(0xf617, fontFamily: 'AuthIcons'),
        onTap: () => Navigator.of(context).pop(PaymentMethodChoice.card),
      ),
      AgSheetOption(
        label: 'Prélèvement SEPA',
        icon: const IconData(0xf639, fontFamily: 'AuthIcons'),
        onTap: () => Navigator.of(context).pop(PaymentMethodChoice.sepa),
      ),
      AgSheetOption(
        label: 'Fermer',
        icon: AgIcons.close,
        onTap: () => Navigator.of(context).pop(),
      ),
    ],
  ),
);
