import 'package:eguardimmo/core/utils/formatters.dart';
import 'package:eguardimmo/core/widgets/underline_tabs.dart';
import 'package:eguardimmo/features/agency/reports/models/analytics_messages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/api_fixtures.dart';
import '../../../../helpers/fakes.dart';
import '../../money/select_helper.dart';
import 'analytics_harness.dart';

String _eur(int minor) => Formatters.money(minor, currency: 'EUR');

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder _tab(String label) =>
    find.descendant(of: find.byType(UnderlineTabs), matching: find.text(label));

void main() {
  testWidgets(
    'vue d’ensemble : indicateurs, occupation et mandants du serveur',
    (tester) async {
      await pumpAnalytics(tester);
      expect(find.text(_eur(7845000)), findsOneWidget);
      expect(find.text('+4,2 % sur un an'), findsOneWidget);
      expect(find.text('10,6 % des loyers'), findsOneWidget);
      expect(find.text('97,1 %'), findsOneWidget);
      expect(find.text(_eur(215000)), findsOneWidget);
      expect(find.text('23 jours'), findsOneWidget);
      expect(find.text('75,0 %'), findsWidgets);
      expect(find.text('Occupés : 5'), findsOneWidget);
      expect(find.text('Awa Diallo'), findsOneWidget);
      expect(find.text('Mandant sans nom'), findsOneWidget);
      expect(find.text(_eur(3560000)), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final size in [const Size(375, 3000), const Size(320, 3000)]) {
    testWidgets('aucun débordement à ${size.width.toInt()} px', (tester) async {
      await pumpAnalytics(tester, size: size, textScale: 1.3);
      expect(find.text('Awa Diallo'), findsOneWidget);
      expect(tester.takeException(), isNull);
      for (final tab in ['Recettes et dépenses', 'Occupation', 'Impayés']) {
        await _tap(tester, _tab(tab));
        expect(tester.takeException(), isNull, reason: tab);
      }
    });
  }

  testWidgets('période : le choix recharge avec les nouvelles bornes', (
    tester,
  ) async {
    final app = await pumpAnalytics(tester);
    await choose(tester, 'Période', '6 derniers mois');
    final call = callsTo(app, '/agency-analytics').last;
    expect(call.query, {'from': '2026-06-01', 'to': '2026-11-30'});
  });

  testWidgets('filtre mandant : choix dans la liste du serveur', (
    tester,
  ) async {
    final app = await pumpAnalytics(tester);
    await _tap(tester, find.text('Mandant : tous ▾'));
    await _tap(
      tester,
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Awa Diallo'),
      ),
    );
    expect(
      callsTo(app, '/agency-analytics').last.query?['mandant'],
      mandantAwa,
    );
    expect(find.text('Mandant : Awa Diallo ▾'), findsOneWidget);
  });

  testWidgets('recherche : le tableau par mandant se filtre', (tester) async {
    await pumpAnalytics(tester);
    await tester.enterText(find.byType(TextField).first, 'sud');
    await tester.pumpAndSettle();
    expect(find.text('Société Immo Sud'), findsOneWidget);
    expect(find.text('Awa Diallo'), findsNothing);
  });

  testWidgets('aucun mandat : message explicatif, jamais un écran vide muet', (
    tester,
  ) async {
    final server = AnalyticsApi()
      ..overrides['GET /agency-analytics'] = apiFixture(
        'agency/reports/analytics/analytics_empty',
      );
    await pumpAnalytics(tester, server: server);
    expect(find.textContaining('Aucun lot sous mandat'), findsWidgets);
    expect(find.textContaining('Aucun mandant n’a de lot'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('403 : module ou rôle expliqué, avec reprise', (tester) async {
    final server = AnalyticsApi()
      ..overrides['GET /agency-analytics'] = forbidden();
    await pumpAnalytics(tester, server: server);
    expect(find.text(AnalyticsMessages.forbidden), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
  });

  testWidgets('422 : trop de lots expliqué, puis reprise réussie', (
    tester,
  ) async {
    final server = AnalyticsApi()
      ..overrides['GET /agency-analytics'] = problem(
        422,
        'finance_too_large',
        'Cette vue dépasse le nombre de lots autorisé.',
      );
    await pumpAnalytics(tester, server: server);
    expect(find.text(AnalyticsMessages.tooLarge), findsOneWidget);
    server.overrides.remove('GET /agency-analytics');
    await _tap(tester, find.text('Réessayer'));
    expect(find.text('Awa Diallo'), findsOneWidget);
  });

  testWidgets('panne réseau : message et bouton de reprise', (tester) async {
    final server = AnalyticsApi()
      ..overrides['GET /agency-analytics'] = networkFailure();
    await pumpAnalytics(tester, server: server);
    expect(find.textContaining('Connexion impossible'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
  });

  testWidgets('export : le CSV du serveur est remis à la feuille de partage', (
    tester,
  ) async {
    final app = await pumpAnalytics(tester);
    await tester.tap(find.byTooltip('Exporter en CSV'));
    await tester.pumpAndSettle();
    final shared = app.sharer.shared.single;
    expect(shared.fileName, 'analytique-2025-12-01-2026-11-30.csv');
    expect(shared.mimeType, 'text/csv');
    expect(shared.bytes, csvBytes);
  });

  testWidgets('export refusé : rôle expliqué, rien n’est partagé', (
    tester,
  ) async {
    final server = AnalyticsApi()
      ..overrides['DOWNLOAD /agency-analytics/export'] = forbidden();
    final app = await pumpAnalytics(tester, server: server);
    await tester.tap(find.byTooltip('Exporter en CSV'));
    await tester.pumpAndSettle();
    expect(find.text(AnalyticsMessages.exportForbidden), findsOneWidget);
    expect(app.sharer.shared, isEmpty);
  });

  testWidgets('recettes et dépenses : résultat et lots du serveur', (
    tester,
  ) async {
    final app = await pumpAnalytics(tester);
    await _tap(tester, _tab('Recettes et dépenses'));
    expect(find.text('Résultat après financement'), findsOneWidget);
    expect(find.text(_eur(1066500 - 130000 - 165000)), findsOneWidget);
    expect(find.text('LOT-A1'), findsOneWidget);
    expect(find.text('Sans lot'), findsOneWidget);
    expect(callsTo(app, '/finance/revenue-expenses').single.query, {
      'from': '2025-12-01',
      'to': '2026-11-30',
    });
  });

  testWidgets('recettes et dépenses : le choix de période recharge la vue', (
    tester,
  ) async {
    final app = await pumpAnalytics(tester);
    await _tap(tester, _tab('Recettes et dépenses'));
    await choose(tester, 'Période', 'Année en cours');
    expect(
      callsTo(app, '/finance/revenue-expenses').last.query?['from'],
      '2026-01-01',
    );
    expect(callsTo(app, '/agency-analytics').last.query?['from'], '2026-01-01');
  });

  testWidgets('occupation : taux par mois et grille par lot', (tester) async {
    await pumpAnalytics(tester);
    await _tap(tester, _tab('Occupation'));
    expect(find.text('Taux d’occupation par mois'), findsOneWidget);
    expect(find.text('75,8 %'), findsOneWidget);
    expect(find.text('100,0 %'), findsOneWidget);
    expect(find.textContaining('LOT-B2 · Immeuble du Port'), findsOneWidget);
  });

  testWidgets('impayés : total, tranches et nombre d’échéances', (
    tester,
  ) async {
    await pumpAnalytics(tester);
    await _tap(tester, _tab('Impayés'));
    expect(find.text(_eur(215000)), findsWidgets);
    expect(find.text('Plus de 90 jours'), findsOneWidget);
    expect(find.text('Aucune échéance'), findsOneWidget);
    expect(find.text('2 échéances'), findsOneWidget);
  });

  testWidgets('finance refusée (403) : message du module', (tester) async {
    final server = AnalyticsApi()
      ..overrides['GET /finance/aging'] = forbidden();
    await pumpAnalytics(tester, server: server);
    await _tap(tester, _tab('Impayés'));
    expect(find.text(AnalyticsMessages.forbidden), findsOneWidget);
  });
}
