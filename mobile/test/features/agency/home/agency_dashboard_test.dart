import 'package:eguardimmo/core/routes/app_location.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/home/models/home_blocks.dart';
import 'package:eguardimmo/features/agency/home/widgets/park_ribbon.dart';
import 'package:eguardimmo/features/agency/home/widgets/week_bars.dart';
import 'package:eguardimmo/features/agency/money/money_route_names.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/fixtures.dart';
import '../../../helpers/harness.dart';

Object? _withRows(RecordedCall call) {
  if (call.method == 'GET' && call.path == '/org/$agencyOrgId') {
    return apiFixture('agency/visits/organization');
  }
  if (call.method == 'GET' && call.path.endsWith('/installments')) {
    return {'data': <Object>[], 'meta': <String, Object?>{}};
  }
  return call.method == 'GET' && call.path.endsWith('/reporting/portfolio')
      ? apiFixture('agency/home_park_rows')
      : agencyApi(call);
}

Future<Harness> _open(
  WidgetTester tester, {
  FakeHandler handler = _withRows,
  Size size = const Size(390, 3600),
  double textScale = 1,
}) async {
  final app = await pumpApp(
    tester,
    handler: handler,
    size: size,
    textScale: textScale,
    profiles: [Fixtures.organizationProfile(kind: 'agency')],
  );
  await tester.tap(profileButton('Voyageur'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Agence Rhône Immo'));
  await tester.pumpAndSettle();
  return app;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

void main() {
  group('58 · tableau de bord', () {
    testWidgets('phrase du jour : retards et baux, nombres finalisés', (
      tester,
    ) async {
      final app = await _open(tester);
      expect(app.router.current, const AppLocation(RouteName.agencyHome));
      expect(find.text('Jeanne Martin'), findsOneWidget);
      expect(
        find.textContaining(
          'Bonjour Jeanne,\n1 locataire en retard, 4 baux à renouveler.',
          findRichText: true,
        ),
        findsOneWidget,
      );
    });

    testWidgets('quatre indicateurs : encaissé, retard, occupation, dépenses', (
      tester,
    ) async {
      await _open(tester);
      expect(find.text('Encaissé'), findsOneWidget);
      expect(find.textContaining('680,00'), findsOneWidget);
      expect(find.text('97,1 % du dû'), findsOneWidget);
      expect(find.text('En retard'), findsOneWidget);
      expect(find.text('1 locataire'), findsOneWidget);
      expect(find.text('Occupation'), findsOneWidget);
      expect(find.text('90,9 %'), findsOneWidget);
      expect(find.text('40 biens loués'), findsOneWidget);
      expect(find.text('Dépenses'), findsOneWidget);
      expect(find.textContaining('Résultat'), findsOneWidget);
    });

    testWidgets('santé du parc : une cellule par bien, toucher = le bien', (
      tester,
    ) async {
      await _open(tester);
      expect(find.text('Santé du parc'), findsOneWidget);
      expect(find.text('44 biens'), findsOneWidget);
      expect(find.text('Touchez un segment pour voir le bien.'), findsOne);
      final origin = tester.getTopLeft(find.byType(ParkRibbon));
      await tester.tapAt(origin + const Offset(10, 22));
      await tester.pumpAndSettle();
      expect(find.text('Résidence Roy · A-1 · loué, à jour'), findsOneWidget);
      await tester.tapAt(origin + const Offset(120, 22));
      await tester.pumpAndSettle();
      expect(find.text('Résidence Roy · A-2 · loyer en retard'), findsOne);
    });

    testWidgets('en direct, semaine, suivi et raccourcis', (tester) async {
      await _open(tester);
      expect(find.text('En direct'), findsOneWidget);
      expect(find.text('Journal ›'), findsOneWidget);
      expect(find.textContaining('Awa Traoré', findRichText: true), findsOne);
      expect(find.text('Cette semaine'), findsOneWidget);
      expect(find.text('Lun.'), findsOneWidget);
      expect(find.text('Dim.'), findsOneWidget);
      expect(find.text('Quittances'), findsOneWidget);
      expect(find.text('Baux'), findsOneWidget);
      expect(find.text('Recouvrements'), findsOneWidget);
      expect(find.text('Reversements aux propriétaires'), findsOneWidget);
      expect(find.text('Awa Diallo'), findsOneWidget);
      expect(find.text('Propriétaire sans nom'), findsOneWidget);
      expect(find.text('Mandats à renouveler'), findsOneWidget);
      expect(find.textContaining('MG-2026-0001'), findsOneWidget);
      expect(find.text('Certificats à renouveler'), findsOneWidget);
      expect(find.text('Baux se terminant sous 90 jours'), findsOneWidget);
      expect(find.text('6 non lus'), findsOneWidget);
      expect(find.textContaining('ientôt'), findsNothing);
    });

    testWidgets('requêtes : portefeuille complet, semaine courante', (
      tester,
    ) async {
      final app = await _open(tester);
      final park = app.api.calls.firstWhere(
        (c) => c.path.endsWith('/reporting/portfolio'),
      );
      expect(park.query?['per_page'], 100);
      final planning = app.api.calls.firstWhere(
        (c) => c.path.endsWith('/planning/events'),
      );
      expect(planning.query?['from'], '2026-11-15');
      expect(
        app.api.calls.map((c) => c.path).where((p) => p.contains('/org/')),
        everyElement(startsWith('/org/$agencyOrgId/')),
      );
    });

    testWidgets('403 sur le journal : « En direct » disparaît sans bruit', (
      tester,
    ) async {
      await _open(
        tester,
        handler: (call) => call.path.endsWith('/activity')
            ? problem(403, 'role_forbidden', 'Réservé aux administrateurs.')
            : _withRows(call),
      );
      expect(find.text('En direct'), findsNothing);
      expect(find.text('Réservé aux administrateurs.'), findsNothing);
      expect(find.text('Santé du parc'), findsOneWidget);
    });

    testWidgets('parc vide : message à la place des cellules', (tester) async {
      await _open(tester, handler: agencyApi);
      expect(find.text('Aucun bien dans le parc.'), findsOneWidget);
    });

    testWidgets('échec sur les reversements : message puis reprise', (
      tester,
    ) async {
      var fail = true;
      await _open(
        tester,
        handler: (call) => call.path.endsWith('/agency-payouts') && fail
            ? networkFailure()
            : _withRows(call),
      );
      expect(find.textContaining('Connexion impossible'), findsOneWidget);
      expect(find.text('Awa Diallo'), findsNothing);
      fail = false;
      await _tap(tester, find.text('Réessayer'));
      expect(find.text('Awa Diallo'), findsOneWidget);
    });

    testWidgets('aucune alerte : « Rien à signaler »', (tester) async {
      await _open(
        tester,
        handler: (call) => call.path.endsWith('/agency-alerts')
            ? {
                'data': {
                  'mandates_to_renew': {'count': 0, 'next': <Object?>[]},
                  'certificates_to_renew': 0,
                  'reports_due': {
                    'period': {'start': '2026-10-01', 'end': '2026-10-31'},
                    'count': 0,
                    'mandant_ids': <Object?>[],
                  },
                },
              }
            : _withRows(call),
      );
      expect(find.text('Rien à signaler pour le moment.'), findsOneWidget);
    });

    for (final (label, destination) in <(String, String)>[
      ('En retard', RouteName.agencyUnpaid),
      ('Occupation', RouteName.agencyPortfolio),
      ('Encaissé', MoneyRoutes.payments),
      ('Dépenses', MoneyRoutes.expenses),
      ('Quittances', MoneyRoutes.receipts),
      ('Baux', RouteName.agencyLeasesHome),
      ('Recouvrements', RouteName.agencyRecoveryHome),
      ('Planning ›', RouteName.agencyPlanningHome),
      ('Messagerie', RouteName.agencyMessages),
      ('Notifications', RouteName.notifications),
    ]) {
      testWidgets('« $label » mène à $destination', (tester) async {
        final app = await _open(tester);
        await _tap(tester, find.text(label));
        expect(app.router.current, AppLocation(destination));
      });
    }

    for (final (width, scale) in [(375.0, 1.0), (320.0, 2.0)]) {
      testWidgets('aucun débordement à $width px, texte ×$scale', (
        tester,
      ) async {
        final previous = FlutterError.onError;
        final overflows = <String>[];
        FlutterError.onError = (details) {
          final text = details.toString();
          if (text.contains('overflowed')) {
            overflows.add(text);
          } else {
            previous?.call(details);
          }
        };
        try {
          await _open(tester, size: Size(width, 4800), textScale: scale);
        } finally {
          FlutterError.onError = previous;
        }
        expect(overflows, isEmpty);
        expect(find.text('Santé du parc'), findsOneWidget);
      });
    }
  });

  group('modèles du tableau de bord', () {
    test('les barres comptent les événements par jour de semaine', () {
      const events = [
        WeekEvent(eventId: 'a', kind: 'visit', title: 'A', day: '2026-11-16'),
        WeekEvent(eventId: 'b', kind: 'visit', title: 'B', day: '2026-11-16'),
        WeekEvent(eventId: 'c', kind: 'visit', title: 'C', day: '2026-11-22'),
      ];
      expect(WeekBars.counts(events), [2, 0, 0, 0, 0, 0, 1]);
    });

    test('une cellule du parc lit l’état et le nom du bien', () {
      final cell = ParkCell.fromJson({
        'unit': {
          'reference': 'A-2',
          'property': {'name': 'Résidence Roy'},
        },
        'state': 'debt',
      });
      expect(cell.name, 'Résidence Roy · A-2');
      expect(cell.state, ParkState.late);
    });
  });
}
