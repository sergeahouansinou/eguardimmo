import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/ruled_facts.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/billing_subscription.dart';

class const SubscriptionSummary({
  super.key,
  required final BillingSubscription subscription,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final status = subscription.status;
    final end = subscription.periodEnd;
    final trialEnd = subscription.trialEndsAt;
    final interval = subscription.interval;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        if (subscription.cancelAtPeriodEnd && end != null)
          InlineMessage(
            tone: PillTone.warning,
            message:
                'Votre abonnement se termine le ${_day(end)}. '
                'Vous gardez votre formule jusqu’à cette date.',
          ),
        if (status == SubscriptionStatus.pastDue)
          const InlineMessage(
            message:
                'Le dernier paiement a échoué. Mettez à jour votre moyen de '
                'paiement pour régulariser l’abonnement.',
          ),
        RuledFacts(
          children: [
            KeyValueRow(label: 'Formule', value: subscription.planName),
            KeyValueRow(
              label: 'Statut',
              value: status.label,
              tone: status.tone,
            ),
            if (trialEnd != null && status == SubscriptionStatus.trialing)
              KeyValueRow(label: 'Fin de l’essai', value: _day(trialEnd)),
            if (interval != null)
              KeyValueRow(label: 'Facturation', value: interval.label),
            if (subscription.periodStart != null && end != null)
              KeyValueRow(
                label: 'Période en cours',
                value: Formatters.dateRange(
                  subscription.periodStart!.toLocal(),
                  end.toLocal(),
                ),
              ),
            if (end != null &&
                !subscription.cancelAtPeriodEnd &&
                subscription.paid)
              KeyValueRow(label: 'Prochaine échéance', value: _day(end)),
          ],
        ),
      ],
    );
  }

  static String _day(DateTime date) => Formatters.dateLong(date.toLocal());
}
