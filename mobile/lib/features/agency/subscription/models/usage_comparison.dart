import 'billing_catalog.dart';
import 'billing_subscription.dart';
import 'feature_labels.dart';
import 'quota_usage.dart';

/// Formule dont on compare les limites à l'usage actuel. `null` = illimité,
/// `0` = fonction non incluse.
class const ComparedPlan({
  required final String code,
  required final String name,
  required final Map<String, int?> limits,
}) {}

class const UsageRow({
  required final String feature,
  required final String label,
  required final String value,
  required final bool hasBar,
  required final int percent,
  required final bool over,
}) {
  bool get warning => !over && percent >= 80;
}

abstract final class UsageComparison() {
  static List<ComparedPlan> options({
    required BillingSubscription subscription,
    required List<QuotaUsage> usage,
    required PlansCatalog? catalog,
  }) {
    final plans = catalog?.plans ?? const <BillingPlan>[];
    final current = ComparedPlan(
      code: subscription.planCode,
      name: subscription.planName,
      limits: {for (final entry in usage) entry.feature: entry.limit},
    );
    return [
      if (!plans.any((plan) => plan.code == subscription.planCode)) current,
      for (final plan in plans)
        if (plan.code == subscription.planCode)
          current
        else
          ComparedPlan(
            code: plan.code,
            name: plan.name,
            limits: {
              for (final entry in usage) entry.feature: _limit(plan, entry),
            },
          ),
    ];
  }

  static int? _limit(BillingPlan plan, QuotaUsage usage) {
    for (final entitlement in plan.entitlements) {
      if (entitlement.feature != usage.feature) continue;
      return entitlement.enabled ? entitlement.limit : 0;
    }
    return usage.limit;
  }

  static List<UsageRow> rows(List<QuotaUsage> usage, ComparedPlan plan) => [
    for (final entry in usage) _row(entry, plan.limits[entry.feature]),
  ];

  static UsageRow _row(QuotaUsage usage, int? limit) {
    final used = FeatureLabels.quantity(usage.feature, usage.used);
    final shown = limit == null
        ? 'illimité'
        : FeatureLabels.quantity(usage.feature, limit);
    final percent = limit == null
        ? 0
        : limit == 0
        ? 100
        : (usage.used * 100 / limit).round().clamp(0, 100);
    return UsageRow(
      feature: usage.feature,
      label: FeatureLabels.of(usage.feature),
      value: '$used / $shown',
      hasBar: limit != null,
      percent: percent,
      over: limit != null && usage.used > limit,
    );
  }

  static int overCount(List<UsageRow> rows) => rows.where((r) => r.over).length;
}
