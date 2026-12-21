import 'package:eguardimmo/core/services/app_clock.dart';
import 'package:eguardimmo/core/state/load_state.dart';
import 'package:eguardimmo/features/agency/reports/models/analytics_messages.dart';
import 'package:eguardimmo/features/agency/reports/models/analytics_period.dart';
import 'package:eguardimmo/features/agency/reports/services/analytics_service.dart';
import 'package:eguardimmo/features/agency/reports/viewmodels/analytics_viewmodel.dart';
import 'package:eguardimmo/features/agency/reports/viewmodels/finance_viewmodels.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fakes.dart';
import 'analytics_harness.dart';

({
  AnalyticsApi server,
  FakeApiClient api,
  AnalyticsViewModel analytics,
  FinanceRevenueViewModel revenue,
  FinanceAgingViewModel aging,
})
_build() {
  final server = AnalyticsApi();
  final api = FakeApiClient(server.call);
  final service = AnalyticsService(api);
  final clock = AppClock(read: () => today);
  return (
    server: server,
    api: api,
    analytics: AnalyticsViewModel(service, orgId, clock),
    revenue: FinanceRevenueViewModel(service, orgId, clock),
    aging: FinanceAgingViewModel(service, orgId),
  );
}

void main() {
  test('chargement : période de 12 mois et aucun filtre envoyé', () async {
    final t = _build();
    await t.analytics.load();
    final call = t.api.calls.single;
    expect(call.path, '/org/$orgId/reporting/agency-analytics');
    expect(call.query, {'from': '2025-12-01', 'to': '2026-11-30'});
    expect(t.analytics.state, isA<Loaded<Object?>>());
  });

  test('mandant et immeuble : envoyés au serveur, rechargés sans l’ancien contexte', () async {
    final t = _build();
    await t.analytics.load();
    await t.analytics.selectMandant(mandantAwa);
    await t.analytics.selectPeriod(AnalyticsPeriod.last6);
    expect(t.api.calls.last.query, {
      'from': '2026-06-01',
      'to': '2026-11-30',
      'mandant': mandantAwa,
    });
    await t.analytics.selectProperty('01a1ef81-7100-7000-8000-000000000002');
    expect(
      t.api.calls.last.query?['property'],
      '01a1ef81-7100-7000-8000-000000000002',
    );
    await t.analytics.selectMandant(null);
    expect(t.api.calls.last.query?.containsKey('mandant'), isFalse);
  });

  test('un identifiant de filtre mal formé n’est jamais envoyé', () async {
    final t = _build();
    await t.analytics.selectMandant('../../etc');
    expect(t.analytics.state, isA<Failed<Object?>>());
    expect(t.api.calls, isEmpty);
  });

  test('403 : message qui explique module et rôle', () async {
    final t = _build();
    t.server.overrides['GET /agency-analytics'] = forbidden();
    await t.analytics.load();
    expect((t.analytics.state as Failed).message, AnalyticsMessages.forbidden);
  });

  test('422 finance_too_large : message en clair', () async {
    final t = _build();
    t.server.overrides['GET /agency-analytics'] = problem(
      422,
      'finance_too_large',
      'Cette vue dépasse le nombre de lots autorisé : réduisez la période ou contactez le support.',
    );
    await t.analytics.load();
    expect((t.analytics.state as Failed).message, AnalyticsMessages.tooLarge);
  });

  test('panne réseau : message du client, pas de liste vide', () async {
    final t = _build();
    t.server.overrides['GET /agency-analytics'] = networkFailure();
    await t.analytics.load();
    expect(t.analytics.state, isA<Failed<Object?>>());
  });

  test('export : fichier du serveur, requête avec la même période', () async {
    final t = _build();
    final file = await t.analytics.export();
    expect(file, isNotNull);
    final call = t.api.calls.single;
    expect(call.method, 'DOWNLOAD');
    expect(
      call.path,
      '/org/$orgId/reporting/agency-analytics/export?from=2025-12-01&to=2026-11-30',
    );
    expect(call.body, {'text/csv'});
    expect(t.analytics.exportError, isNull);
  });

  test('export refusé (403) : rôle expliqué, aucun fichier', () async {
    final t = _build();
    t.server.overrides['DOWNLOAD /agency-analytics/export'] = forbidden();
    expect(await t.analytics.export(), isNull);
    expect(t.analytics.exportError, AnalyticsMessages.exportForbidden);
  });

  test('finance : ne charge qu’à la demande, une fois par période', () async {
    final t = _build();
    expect(t.api.calls, isEmpty);
    await t.revenue.show(AnalyticsPeriod.last12);
    await t.revenue.show(AnalyticsPeriod.last12);
    expect(t.api.calls, hasLength(1));
    expect(t.api.calls.single.query, {
      'from': '2025-12-01',
      'to': '2026-11-30',
    });
    await t.revenue.show(AnalyticsPeriod.thisYear);
    expect(t.api.calls, hasLength(2));
    expect(t.api.calls.last.query?['from'], '2026-01-01');
  });

  test(
    'finance : un échec est rechargé à la réouverture de l’onglet',
    () async {
      final t = _build();
      t.server.overrides['GET /finance/revenue-expenses'] = networkFailure();
      await t.revenue.show(AnalyticsPeriod.last12);
      expect(t.revenue.state, isA<Failed<Object?>>());
      t.server.overrides.remove('GET /finance/revenue-expenses');
      await t.revenue.show(AnalyticsPeriod.last12);
      expect(t.revenue.state, isA<Loaded<Object?>>());
    },
  );

  test('balance âgée : un seul chargement, 403 expliqué', () async {
    final t = _build();
    await t.aging.ensureLoaded();
    await t.aging.ensureLoaded();
    expect(t.api.calls, hasLength(1));
    final denied = _build();
    denied.server.overrides['GET /finance/aging'] = forbidden();
    await denied.aging.ensureLoaded();
    expect((denied.aging.state as Failed).message, AnalyticsMessages.forbidden);
  });
}
