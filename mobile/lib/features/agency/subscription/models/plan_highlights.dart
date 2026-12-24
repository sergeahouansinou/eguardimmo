import 'billing_catalog.dart';
import 'feature_labels.dart';

/// Trois lignes de points forts d'une formule, tirées de ses droits : aucun
/// texte commercial n'est inventé côté application.
abstract final class PlanHighlights() {
  static const _groups = [
    ['properties', 'users'],
    ['tenants', 'leases', 'inspections'],
    ['storage_mb', 'signatures_monthly'],
  ];

  static List<String> of(BillingPlan plan) {
    final byFeature = {for (final e in plan.entitlements) e.feature: e};
    final lines = <String>[];
    for (final group in _groups) {
      final entries = [for (final feature in group) ?byFeature[feature]];
      if (entries.isEmpty) continue;
      final values = {for (final e in entries) FeatureLabels.entitlement(e)};
      lines.add(
        values.length == 1 && entries.length > 1
            ? '${entries.map((e) => FeatureLabels.of(e.feature)).join(', ')} : '
                  '${values.single.toLowerCase()}'
            : entries
                  .map(
                    (e) =>
                        '${FeatureLabels.of(e.feature)} : '
                        '${FeatureLabels.entitlement(e).toLowerCase()}',
                  )
                  .join(', '),
      );
    }
    return lines;
  }
}
