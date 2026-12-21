import 'package:eguardimmo/features/agency/reports/models/analytics_models.dart';
import 'package:eguardimmo/features/agency/reports/models/analytics_period.dart';
import 'package:eguardimmo/features/agency/reports/models/finance_models.dart';
import 'package:eguardimmo/features/agency/reports/widgets/analytics_format.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/api_fixtures.dart';

Map<String, Object?> _data(String name) =>
    (apiObject('agency/reports/analytics/$name'))['data']!
        as Map<String, Object?>;

void main() {
  test('analytique : indicateurs, mois, occupation, mandants et facettes', () {
    final analytics = AgencyAnalytics.fromJson(_data('analytics'));
    expect(analytics.currency, 'EUR');
    expect(analytics.from, DateTime(2025, 12));
    expect(analytics.kpis.rentCollected.minor, 7845000);
    expect(analytics.kpis.rentCollectedChangeBp, 420);
    expect(analytics.kpis.collectionRateBp, 9714);
    expect(analytics.kpis.reletting.averageDays, 23);
    expect(analytics.months, hasLength(12));
    expect(analytics.months.first.start, DateTime(2025, 12));
    expect(analytics.occupancy.rateBp, 7500);
    expect(analytics.mandants.map((m) => m.label), [
      'Awa Diallo',
      'Société Immo Sud',
      'Mandant sans nom',
    ]);
    expect(analytics.mandants.first.net.minor, 3560000);
    expect(
      analytics.facets.properties.first.label,
      'Résidence Les Cèdres · Lyon',
    );
    expect(analytics.hasActivity, isTrue);
  });

  test('analytique vide : valeurs nulles lues, aucune activité', () {
    final analytics = AgencyAnalytics.fromJson(_data('analytics_empty'));
    expect(analytics.kpis.rentCollectedChangeBp, isNull);
    expect(analytics.kpis.collectionRateBp, isNull);
    expect(analytics.kpis.reletting.averageDays, isNull);
    expect(analytics.occupancy.rateBp, isNull);
    expect(analytics.mandants, isEmpty);
    expect(analytics.hasActivity, isFalse);
  });

  test(
    'réponse sans indicateurs : erreur de format, pas de valeur par défaut',
    () {
      final broken = {..._data('analytics')}..remove('kpis');
      expect(() => AgencyAnalytics.fromJson(broken), throwsFormatException);
    },
  );

  test('recettes et dépenses : totaux, mois et lot sans référence', () {
    final data = FinanceRevenueExpenses.fromJson(_data('revenue_expenses'));
    expect(data.months, hasLength(3));
    expect(data.months.first.rent.minor, 300000);
    expect(data.months.first.revenue.minor, 352000);
    expect(data.months.first.netAfterFinancing.minor, 352000 - 25000 - 55000);
    expect(data.revenue.minor, 1066500);
    expect(data.units.last.unitId, isNull);
    expect(data.units.last.label, 'Sans lot');
  });

  test('occupation : états lus, état inconnu refusé', () {
    final data = FinanceOccupancy.fromJson(_data('occupancy'));
    expect(data.units.first.months.last.state, OccupancyState.notice);
    expect(data.units.last.months.first.state, OccupancyState.vacant);
    expect(data.summary[1].rateBp, 7581);
    final broken = {
      'unit_id': 'x',
      'unit_reference': null,
      'property_name': null,
      'months': [
        {'month': '2026-09', 'state': 'closed', 'occupied_days': 0, 'days': 30},
      ],
    };
    expect(() => OccupancyUnit.fromJson(broken), throwsFormatException);
  });

  test('balance âgée : tranches dans l’ordre du serveur', () {
    final data = FinanceAging.fromJson(_data('aging'));
    expect(data.buckets.map((b) => b.bucket), AgingBucketKey.values);
    expect(data.total.minor, 215000);
    expect(data.count, 4);
    expect(data.asOf, DateTime(2026, 11, 15));
  });

  test('périodes : bornes calculées depuis la date du jour', () {
    final today = DateTime(2026, 11, 15);
    expect(AnalyticsPeriod.last12.range(today), (
      from: '2025-12-01',
      to: '2026-11-30',
    ));
    expect(AnalyticsPeriod.last6.range(today), (
      from: '2026-06-01',
      to: '2026-11-30',
    ));
    expect(AnalyticsPeriod.thisYear.range(today), (
      from: '2026-01-01',
      to: '2026-12-31',
    ));
    expect(AnalyticsPeriod.previousYear.range(today), (
      from: '2025-01-01',
      to: '2025-12-31',
    ));
    expect(AnalyticsPeriod.last12.range(DateTime(2026, 2, 10)), (
      from: '2025-03-01',
      to: '2026-02-28',
    ));
  });

  test('points de base : arrondi au dixième, signe explicite', () {
    expect(AnalyticsFormat.percent(9714), '97,1 %');
    expect(AnalyticsFormat.percent(9759), '97,6 %');
    expect(AnalyticsFormat.percent(0), '0,0 %');
    expect(AnalyticsFormat.signedPercent(420), '+4,2 %');
    expect(AnalyticsFormat.signedPercent(-350), '−3,5 %');
    expect(AnalyticsFormat.signedPercent(0), '0,0 %');
  });
}
