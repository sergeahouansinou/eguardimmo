import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../org_ui/ag_badge.dart';
import '../../org_ui/ag_fields.dart';
import '../../org_ui/ag_reg.dart';
import '../../org_ui/ag_style.dart';
import '../models/billing_catalog.dart';
import '../models/billing_subscription.dart';
import '../models/plan_highlights.dart';

/// Choix de la périodicité puis de la formule (liste à choix unique).
class const PlanPicker({
  super.key,
  required final PlansCatalog catalog,
  required final BillingSubscription subscription,
  required final String? selected,
  required final BillingInterval interval,
  required final ValueChanged<String> onSelect,
  required final ValueChanged<BillingInterval> onInterval,
}) extends StatelessWidget {
  static const _radioOn = IconData(0xf3ff, fontFamily: 'AuthIcons');
  static const _radioOff = IconData(0xf401, fontFamily: 'AuthIcons');

  @override
  Widget build(BuildContext context) {
    final plans = catalog.plans;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AgLayout.gap,
      children: [
        AgSegments<BillingInterval>(
          semanticLabel: 'Périodicité',
          options: const [
            (BillingInterval.month, 'Mensuel'),
            (BillingInterval.year, 'Annuel'),
          ],
          selected: interval,
          onSelected: onInterval,
        ),
        if (plans.isEmpty)
          const AgNote(text: 'Aucune formule n’est proposée pour le moment.')
        else
          Semantics(
            container: true,
            label: 'Formules',
            child: Column(
              spacing: 4,
              children: [
                for (final plan in plans)
                  _Plan(
                    plan: plan,
                    interval: interval,
                    selected: plan.code == selected,
                    tag: _tag(plan),
                    iconOn: _radioOn,
                    iconOff: _radioOff,
                    onTap: () => onSelect(plan.code),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  String? _tag(BillingPlan plan) {
    if (plan.code != subscription.planCode) return null;
    return subscription.status == SubscriptionStatus.trialing
        ? 'Essai en cours'
        : 'Actuelle';
  }
}

class const _Plan({
  required final BillingPlan plan,
  required final BillingInterval interval,
  required final bool selected,
  required final String? tag,
  required final IconData iconOn,
  required final IconData iconOff,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final price = plan.priceFor(interval);
    final priceText = price == null
        ? 'Indisponible'
        : price.amount == 0
        ? 'Gratuit'
        : '${Formatters.money(price.amount, currency: price.currency)} / ${interval.unit}';
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      label: '${plan.name}, $priceText',
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.all(selected ? 9 : 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: selected
                ? EgBrightness.pick(
                    const Color(0xFFF1F6F7),
                    EgTokens.darkBgMuted,
                  )
                : null,
            border: Border.all(
              color: selected ? AgC.accent : Colors.transparent,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              Icon(
                selected ? iconOn : iconOff,
                size: 22,
                color: selected ? AgC.accent : AgC.muted,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 2,
                      children: [
                        Wrap(
                          spacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(plan.name, style: AgText.title),
                            if (tag != null)
                              AgBadge(label: tag!, tone: AgTone.ok),
                          ],
                        ),
                        Text(priceText, style: AgText.amount),
                      ],
                    ),
                    for (final line in PlanHighlights.of(plan))
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 6,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 6),
                            child: SizedBox.square(
                              dimension: 5,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: AgC.accentFill,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              line,
                              style: TextStyle(
                                fontSize: 12,
                                height: 16 / 12,
                                color: AgC.text2,
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
