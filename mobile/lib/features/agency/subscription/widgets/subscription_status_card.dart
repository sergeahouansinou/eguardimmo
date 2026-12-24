import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../org_ui/ag_badge.dart';
import '../../org_ui/ag_icon_chip.dart';
import '../../org_ui/ag_meter.dart';
import '../../org_ui/ag_reg.dart';
import '../../org_ui/ag_style.dart';
import '../models/billing_subscription.dart';
import 'subscription_tones.dart';

/// Carte d'état de la formule (`.card.bar`) : titre, statut, et pour un essai
/// la jauge des jours écoulés avec la date de bascule.
class const SubscriptionStatusCard({
  super.key,
  required final BillingSubscription subscription,
  required final DateTime now,
}) extends StatelessWidget {
  static const defaultTrialDays = 15;

  @override
  Widget build(BuildContext context) {
    final status = subscription.status;
    final end = subscription.periodEnd;
    final trialEnd = subscription.trialEndsAt;
    final tone = status.agTone;
    final (head, sub) = _heading();
    return AgCard(
      framed: true,
      gap: 8,
      children: [
        Row(
          spacing: 10,
          children: [
            AgIconChip(icon: _icon, tone: tone),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(head, style: AgText.title),
                  Text(sub, style: AgText.caption),
                ],
              ),
            ),
            Flexible(
              flex: 0,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 120),
                child: AgBadge(label: status.label, tone: tone),
              ),
            ),
          ],
        ),
        if (status == SubscriptionStatus.trialing && trialEnd != null)
          ..._trial(trialEnd),
        if (status != SubscriptionStatus.trialing && end != null)
          ?_periodRow(end),
        ?_note(),
      ],
    );
  }

  static const _icon = IconData(0xf617, fontFamily: 'AuthIcons');

  (String, String) _heading() {
    final end = subscription.periodEnd;
    final day = end == null ? null : Formatters.dateLong(end.toLocal());
    return switch (subscription.status) {
      SubscriptionStatus.trialing => (
        'Essai complet',
        'Formule d’essai : ${subscription.planName}',
      ),
      SubscriptionStatus.free => (
        'Formule ${subscription.planName}',
        'Sans engagement',
      ),
      SubscriptionStatus.active => (
        'Formule ${subscription.planName}',
        [
          ?subscription.interval?.label,
          ?day == null ? null : 'prochaine échéance $day',
        ].join(' · '),
      ),
      SubscriptionStatus.pastDue => (
        'Formule ${subscription.planName}',
        'Le dernier paiement a échoué',
      ),
      SubscriptionStatus.cancelling => (
        'Formule ${subscription.planName}',
        day == null ? 'Résiliation programmée' : 'Active jusqu’au $day',
      ),
      SubscriptionStatus.ended => (
        'Formule ${subscription.planName}',
        'Abonnement terminé',
      ),
    };
  }

  List<Widget> _trial(DateTime trialEnd) {
    final end = trialEnd.toLocal();
    final start = subscription.periodStart?.toLocal();
    final totalDays = start == null || !end.isAfter(start)
        ? defaultTrialDays
        : end.difference(start).inDays.clamp(1, 366);
    final begin = start ?? end.subtract(const Duration(days: defaultTrialDays));
    final elapsed = now.difference(begin).inDays.clamp(0, totalDays);
    final left = (totalDays - elapsed).clamp(0, totalDays);
    return [
      AgMeter(
        ratio: elapsed / totalDays,
        semanticLabel: '$elapsed jours sur $totalDays écoulés',
      ),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        spacing: 8,
        children: [
          Text(Formatters.dateLong(begin), style: AgText.caption),
          Flexible(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: left > 1
                        ? '$left jours restants'
                        : '$left jour restant',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AgC.text,
                    ),
                  ),
                  TextSpan(text: ' · ${Formatters.dateLong(end)}'),
                ],
              ),
              textAlign: TextAlign.end,
              style: AgText.caption,
            ),
          ),
        ],
      ),
    ];
  }

  Widget? _periodRow(DateTime end) {
    final start = subscription.periodStart;
    if (start == null) return null;
    return AgKv(
      label: 'Période en cours',
      value: Formatters.dateRange(start.toLocal(), end.toLocal()),
      ruled: false,
    );
  }

  Widget? _note() {
    final end = subscription.periodEnd;
    final day = end == null ? null : Formatters.dateLong(end.toLocal());
    return switch (subscription.status) {
      SubscriptionStatus.trialing => AgNote(
        icon: AgIcons.info,
        text: subscription.trialEndsAt == null
            ? 'Aucune donnée n’est supprimée ni masquée.'
            : 'Sans souscription, l’agence repasse en Gratuit le '
                  '${Formatters.dateLong(subscription.trialEndsAt!.toLocal())}. '
                  'Aucune donnée n’est supprimée ni masquée.',
      ),
      SubscriptionStatus.cancelling => AgNote(
        icon: AgIcons.warning,
        color: AgC.warn,
        text:
            'Votre abonnement se termine${day == null ? '' : ' le $day'}. '
            'Vous gardez votre formule jusqu’à cette date. '
            'Aucune donnée n’est supprimée ni masquée.',
      ),
      SubscriptionStatus.pastDue => const AgNote(
        icon: AgIcons.warning,
        color: AgC.error,
        text:
            'Le dernier paiement a échoué. Mettez à jour votre moyen de '
            'paiement pour régulariser l’abonnement.',
      ),
      SubscriptionStatus.free => const AgNote(
        text:
            'Passez à une formule payante pour lever les limites. '
            'Aucune donnée n’est supprimée ni masquée.',
      ),
      _ => null,
    };
  }
}
