import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/ruled_facts.dart';
import '../models/billing_catalog.dart';
import '../models/billing_subscription.dart';
import '../models/feature_labels.dart';

class const PlanChoice({
  required final BillingPlan plan,
  required final BillingInterval interval,
}) {}

/// Détail d'une formule et confirmation du changement : le prix et le prorata
/// sont annoncés avant que la personne ne valide.
Future<PlanChoice?> showPlanSheet(
  BuildContext context, {
  required BillingPlan plan,
  required BillingSubscription subscription,
  required bool canChange,
}) => showAppSheet<PlanChoice>(
  context,
  builder: (_) =>
      _PlanSheet(plan: plan, subscription: subscription, canChange: canChange),
);

class const _PlanSheet({
  required final BillingPlan plan,
  required final BillingSubscription subscription,
  required final bool canChange,
}) extends StatefulWidget {
  @override
  State<_PlanSheet> createState() => _PlanSheetState();
}

class _PlanSheetState() extends State<_PlanSheet> {
  late BillingInterval _interval = _initial();

  BillingInterval _initial() {
    final intervals = widget.plan.intervals;
    final current = widget.subscription.interval;
    if (current != null && intervals.contains(current)) return current;
    return intervals.isEmpty ? BillingInterval.month : intervals.first;
  }

  bool get _isCurrent =>
      widget.plan.code == widget.subscription.planCode &&
      (widget.subscription.firstPurchase ||
          widget.subscription.interval == _interval);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final plan = widget.plan;
    final subscription = widget.subscription;
    final price = plan.priceFor(_interval);
    final end = subscription.periodEnd;
    final firstPurchase = subscription.firstPurchase;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(plan.name, style: theme.textTheme.titleLarge),
        ),
        const SizedBox(height: AppSpacing.md),
        if (plan.intervals.length > 1)
          ChipRow(
            children: [
              for (final interval in plan.intervals)
                AppChoiceChip(
                  label: interval.label,
                  selected: interval == _interval,
                  onSelected: () => setState(() => _interval = interval),
                ),
            ],
          ),
        if (price != null) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            '${Formatters.money(price.amount, currency: price.currency)} HT '
            'par ${_interval.unit}',
            style: theme.textTheme.titleMedium,
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        RuledFacts(
          children: [
            for (final entitlement in plan.entitlements)
              KeyValueRow(
                label: FeatureLabels.of(entitlement.feature),
                value: FeatureLabels.entitlement(entitlement),
              ),
          ],
        ),
        if (widget.canChange && price != null) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(
            firstPurchase
                ? 'Vous serez redirigé vers la page de paiement sécurisée '
                      'pour régler ${Formatters.money(price.amount, currency: price.currency)} HT. '
                      'La formule s’active à la confirmation du paiement.'
                : 'Le changement est immédiat. Le prorata de la période en '
                      'cours${end == null ? '' : ' (jusqu’au ${Formatters.dateLong(end.toLocal())})'} '
                      'est calculé et facturé tout de suite.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.lg),
          if (_isCurrent)
            Text('Formule actuelle', style: theme.textTheme.labelLarge)
          else
            AppButton(
              label: firstPurchase
                  ? 'Souscrire et payer'
                  : 'Confirmer le changement',
              expanded: true,
              onPressed: () =>
                  Navigator.of(context)
                      .pop(PlanChoice(plan: plan, interval: _interval)),
            ),
        ],
      ],
    );
  }
}
