import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/register_row.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/billing_catalog.dart';
import '../models/billing_subscription.dart';

class const PlansSection({
  super.key,
  required final PlansCatalog catalog,
  required final BillingSubscription subscription,
  required final void Function(BillingPlan plan) onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final plans = catalog.plans;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Formules disponibles'),
        if (!catalog.onlinePayment) ...[
          const InlineMessage(
            tone: PillTone.warning,
            message:
                'Le paiement en ligne n’est pas disponible pour cette agence : '
                'les formules sont affichées à titre indicatif.',
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (plans.isEmpty)
          const InlineMessage(
            tone: PillTone.info,
            message: 'Aucune formule n’est proposée pour le moment.',
          )
        else
          for (var i = 0; i < plans.length; i++)
            RuledItem(
              position: RuledPosition.of(i, plans.length),
              child: _PlanRow(
                plan: plans[i],
                current: plans[i].code == subscription.planCode,
                onTap: () => onOpen(plans[i]),
              ),
            ),
        const SizedBox(height: AppSpacing.section),
      ],
    );
  }
}

class const _PlanRow({
  required final BillingPlan plan,
  required final bool current,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final monthly = plan.monthly;
    final yearly = plan.yearly;
    return RegisterRow(
      title: plan.name,
      amount: monthly == null ? null : _price(monthly),
      subtitle: switch ((monthly, yearly)) {
        (_?, final y?) => 'HT par mois · ou ${_price(y)} HT par an',
        (_?, null) => 'HT par mois',
        (null, final y?) => '${_price(y)} HT par an',
        (null, null) => null,
      },
      status: current
          ? const StatusPill(label: 'Formule actuelle', tone: PillTone.success)
          : null,
      onTap: onTap,
    );
  }

  static String _price(Money money) =>
      Formatters.moneyCompact(money.amount, currency: money.currency);
}
