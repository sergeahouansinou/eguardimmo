import 'dart:async';

import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/reports/models/hub_period.dart';
import 'package:eguardimmo/features/agency/reports/models/report_kind.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../money/select_helper.dart';
import 'reports_harness.dart';

const _tall = Size(390, 2400);
final _listedId =
    (apiObject('agency/reports/reports_list')['data']! as List<Object?>)
            .cast<Map<String, Object?>>()
            .first['id']!
        as String;

String _money(String text) => text
    .replaceAllMapped(RegExp(r'(\d) (?=\d)'), (m) => '${m[1]}\u202f')
    .replaceAll(' €', '\u00a0€');

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder _tapOnText(String text) => find.text(text).first;

void main() {
  group('accueil Rapports (184)', () {
    testWidgets('contenu : période, chiffres du hub et comptes rendus', (
      tester,
    ) async {
      await pumpReports(tester, size: _tall);
      expect(find.text('Rapports'), findsOneWidget);
      expect(find.text('Déc. 2026'), findsOneWidget);
      expect(find.text('Net sur la période'), findsOneWidget);
      expect(find.text(_money('9 365,00 €')), findsOneWidget);
      expect(find.text('4 locataires au 15 nov.'), findsOneWidget);
      expect(find.text(_money('2 150,00 €')), findsOneWidget);
      expect(find.text('2 lots suivis'), findsOneWidget);
      expect(find.text('75,3 %'), findsOneWidget);
      expect(find.text('1 à traiter'), findsOneWidget);
      expect(find.text('2 documents'), findsOneWidget);
      expect(find.text('William Gimenez'), findsNWidgets(2));
      expect(find.text('Déc. 2026 · prêt à publier'), findsOneWidget);
      expect(find.text('Nov. 2026 · CR-2027-0001'), findsOneWidget);
      expect(find.text('Généré'), findsOneWidget);
      expect(find.text('Publié'), findsOneWidget);
    });

    testWidgets('chargement : chiffres et liste attendent le serveur', (
      tester,
    ) async {
      final list = Completer<Object?>();
      final server = ReportsApi()
        ..overrides['GET /reporting/management-reports'] = list.future;
      await pumpReports(tester, size: _tall, server: server);
      expect(find.text('Rapports'), findsOneWidget);
      expect(find.text('Comptes rendus de gestion'), findsNWidgets(2));
      expect(find.text('William Gimenez'), findsNothing);
      expect(find.text('Réessayer'), findsNothing);
      expect(find.text('Aucun compte rendu'), findsNothing);
      list.complete(apiFixture('agency/reports/reports_list'));
      await tester.pumpAndSettle();
      expect(find.text('William Gimenez'), findsNWidgets(2));
    });

    testWidgets('liste vide : message explicatif', (tester) async {
      final server = ReportsApi()
        ..list = {
          'data': <Object?>[],
          'links': <String, Object?>{},
          'meta': {'next_cursor': null},
        };
      await pumpReports(tester, size: _tall, server: server);
      expect(find.text('Aucun compte rendu'), findsOneWidget);
      expect(
        find.text('Les comptes rendus générés apparaissent ici.'),
        findsOneWidget,
      );
      expect(find.text('0 à traiter'), findsOneWidget);
    });

    testWidgets('403 sur la liste : erreur puis nouvel essai', (tester) async {
      final server = ReportsApi()
        ..overrides['GET /reporting/management-reports'] = forbidden();
      final app = await pumpReports(tester, size: _tall, server: server);
      expect(
        find.text('Vous n’avez pas accès à cette ressource.'),
        findsOneWidget,
      );
      expect(find.text('Aucun compte rendu'), findsNothing);
      server.overrides.clear();
      await _tap(tester, find.text('Réessayer'));
      expect(find.text('William Gimenez'), findsNWidgets(2));
      expect(
        callsTo(app, 'GET', '/reporting/management-reports'),
        hasLength(2),
      );
    });

    testWidgets('panne d’un chiffre : les autres restent affichés', (
      tester,
    ) async {
      final server = ReportsApi()
        ..overrides['GET /reporting/finance/occupancy'] = problem(
          500,
          'server_error',
          'Erreur du serveur.',
        );
      await pumpReports(tester, size: _tall, server: server);
      expect(find.text(_money('9 365,00 €')), findsOneWidget);
      expect(find.text(_money('2 150,00 €')), findsOneWidget);
      expect(find.text('Réessayer'), findsOneWidget);
      expect(find.text('75,3 %'), findsNothing);
      server.overrides.clear();
      await _tap(tester, find.text('Réessayer'));
      expect(find.text('75,3 %'), findsOneWidget);
      expect(find.text('Réessayer'), findsNothing);
    });

    testWidgets('période : 12 mois relit les chiffres sur la nouvelle plage', (
      tester,
    ) async {
      final app = await pumpReports(tester, size: _tall);
      await _tap(tester, find.text('12 mois'));
      expect(find.text('Janv. – déc. 2026'), findsOneWidget);
      final call = callsTo(app, 'GET', '/finance/revenue-expenses').last;
      expect(call.query, {'from': '2026-01-01', 'to': '2026-12-31'});
      expect(
        callsTo(app, 'GET', '/finance/occupancy').last.query!['from'],
        '2026-01-01',
      );
    });

    testWidgets('catégories : Finances masque les comptes rendus', (
      tester,
    ) async {
      await pumpReports(tester, size: _tall);
      await choose(tester, 'Catégorie', 'Finances');
      expect(find.text('William Gimenez'), findsNothing);
      expect(find.text('Impayés'), findsOneWidget);
      await choose(tester, 'Catégorie', 'Propriétaires');
      expect(find.text('Impayés'), findsNothing);
      expect(find.text('William Gimenez'), findsNWidgets(2));
      await choose(tester, 'Catégorie', 'Tous');
      expect(find.text('Impayés'), findsOneWidget);
    });

    testWidgets('ouverture d’un chiffre : rapport et période transmis', (
      tester,
    ) async {
      final app = await pumpReports(tester, size: _tall);
      await _tap(tester, find.text('12 mois'));
      await _tap(tester, _tapOnText('Occupation'));
      final settings = app.navigated.last;
      expect(settings.name, RouteName.agencyReport);
      final args = settings.arguments! as FigureReportArgs;
      expect(args.kind, ReportKind.occupancy);
      expect(args.period, HubPeriod.year);
    });

    testWidgets('ouverture d’un compte rendu', (tester) async {
      final app = await pumpReports(tester, size: _tall);
      await _tap(tester, find.text('Déc. 2026 · prêt à publier'));
      final settings = app.navigated.last;
      expect(settings.name, RouteName.agencyReport);
      expect((settings.arguments! as ResourceArgs).id, _listedId);
    });

    testWidgets('comptes rendus dus : création des brouillons avec clé', (
      tester,
    ) async {
      final server = ReportsApi()
        ..list = listWithDue({mandantId: 'William Gimenez'});
      final app = await pumpReports(tester, size: _tall, server: server);
      expect(find.text('1 compte rendu dû'), findsOneWidget);
      expect(find.text('Période close : décembre 2026'), findsOneWidget);
      await _tap(tester, find.text('Créer les brouillons'));
      final post = callsTo(app, 'POST', '/reporting/management-reports').single;
      final body = post.body! as Map<String, Object?>;
      expect(post.headers!['Idempotency-Key'], isNotEmpty);
      expect(body['mode'], 'draft');
      expect(body['mandant_ids'], [mandantId]);
      expect(body['period_start'], '2026-12-01');
      expect(body['period_end'], '2026-12-31');
      expect(find.text('1 brouillon créé'), findsOneWidget);
      expect(
        callsTo(app, 'GET', '/reporting/management-reports'),
        hasLength(2),
      );
    });

    testWidgets('création des brouillons refusée : message du serveur', (
      tester,
    ) async {
      final server = ReportsApi()
        ..list = listWithDue({mandantId: 'William Gimenez'})
        ..overrides['POST /reporting/management-reports'] = apiProblem(
          'agency/reports/problem_validation_store',
          status: 422,
        );
      await pumpReports(tester, size: _tall, server: server);
      await _tap(tester, find.text('Créer les brouillons'));
      expect(find.textContaining('brouillon créé'), findsNothing);
      expect(find.textContaining('mandant ids'), findsOneWidget);
    });

    testWidgets(
      'lecture seule : dus visibles, ni création ni nouveau compte rendu',
      (tester) async {
        final server = ReportsApi()
          ..overrides['GET /roles'] = readOnlyRoles()
          ..list = listWithDue({mandantId: 'William Gimenez'});
        await pumpReports(tester, size: _tall, server: server);
        expect(find.text('1 compte rendu dû'), findsOneWidget);
        expect(find.text('Créer les brouillons'), findsNothing);
        expect(find.text('Nouveau compte rendu'), findsNothing);
      },
    );

    testWidgets('responsable : nouveau compte rendu ouvre la feuille', (
      tester,
    ) async {
      await pumpReports(tester, size: _tall);
      await _tap(tester, find.text('Nouveau compte rendu'));
      expect(find.text('Nouveaux comptes rendus'), findsOneWidget);
    });

    for (final (label, route) in [
      ('Analytique', RouteName.agencyAnalytics),
      ('Attestations', RouteName.agencyAttestations),
    ]) {
      testWidgets('lien $label : ouvre la route dédiée', (tester) async {
        final app = await pumpReports(tester, size: _tall);
        await _tap(tester, find.text(label));
        expect(app.navigated.last.name, route);
      });
    }

    testWidgets('lien À produire par mandant : tableau de la période', (
      tester,
    ) async {
      await pumpReports(tester, size: _tall);
      await _tap(tester, find.text('À produire par mandant'));
      expect(find.text('1 publié'), findsOneWidget);
      expect(find.text('CR-2027-0001'), findsWidgets);
    });

    testWidgets('lien Registres : onglets des registres', (tester) async {
      await pumpReports(tester, size: _tall);
      await _tap(tester, find.text('Registres'));
      expect(find.text('Contacts'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    group('exports', () {
      testWidgets('loyers et dépenses : CSV partagé sur la plage choisie', (
        tester,
      ) async {
        final server = ReportsApi()
          ..overrides['DOWNLOAD /reporting/agency-analytics/export'] = csvBytes;
        final app = await pumpReports(tester, size: _tall, server: server);
        await _tap(tester, find.byTooltip('Exporter'));
        expect(find.text('Exporter les rapports'), findsOneWidget);
        await _tap(tester, find.text('Loyers et dépenses (CSV)'));
        final shared = app.sharer.shared.single;
        expect(shared.mimeType, 'text/csv');
        expect(shared.bytes, csvBytes);
        expect(find.text('Export prêt : Loyers et dépenses (CSV)'), findsOne);
      });

      testWidgets('compte rendu de gestion : PDF du dernier document', (
        tester,
      ) async {
        final app = await pumpReports(tester, size: _tall);
        await _tap(tester, find.byTooltip('Exporter'));
        await _tap(tester, find.text('Compte rendu de gestion (PDF)'));
        final shared = app.sharer.shared.single;
        expect(shared.mimeType, 'application/pdf');
        expect(shared.bytes, pdfBytes);
        expect(
          callsTo(app, 'DOWNLOAD', '/management-reports/$_listedId/pdf'),
          hasLength(1),
        );
      });

      testWidgets('sans compte rendu : message honnête, rien de partagé', (
        tester,
      ) async {
        final server = ReportsApi()
          ..list = {
            'data': <Object?>[],
            'links': <String, Object?>{},
            'meta': {'next_cursor': null},
          };
        final app = await pumpReports(tester, size: _tall, server: server);
        await _tap(tester, find.byTooltip('Exporter'));
        await _tap(tester, find.text('Compte rendu de gestion (PDF)'));
        expect(app.sharer.shared, isEmpty);
        expect(find.textContaining('Aucun compte rendu à exporter'), findsOne);
      });

      testWidgets('pas de balance âgée : le serveur n’a pas ce fichier', (
        tester,
      ) async {
        await pumpReports(tester, size: _tall);
        await _tap(tester, find.byTooltip('Exporter'));
        expect(find.textContaining('Balance âgée des impayés'), findsNothing);
      });

      testWidgets('relevé du compte propriétaire : fichier du serveur', (
        tester,
      ) async {
        final app = await pumpReports(tester, size: _tall);
        await _tap(tester, find.byTooltip('Exporter'));
        await _tap(tester, find.text('Relevé du compte propriétaire (CSV)'));
        expect(app.sharer.shared.single.mimeType, 'text/csv');
        final call = app.api.calls.lastWhere((c) => c.method == 'DOWNLOAD');
        expect(call.path, contains('/statement?'));
        expect(call.path, contains('format=csv'));
      });

      testWidgets('Fermer referme la feuille sans export', (tester) async {
        final app = await pumpReports(tester, size: _tall);
        await _tap(tester, find.byTooltip('Exporter'));
        await _tap(tester, find.text('Fermer'));
        expect(find.text('Exporter les rapports'), findsNothing);
        expect(app.sharer.shared, isEmpty);
      });
    });

    for (final (size, scale) in [
      (const Size(375, 700), 1.0),
      (const Size(320, 640), 1.0),
      (const Size(320, 640), 2.0),
    ]) {
      testWidgets(
        '${size.width.toInt()} px, texte à ${(scale * 100).toInt()} % : '
        'aucun débordement',
        (tester) async {
          await pumpReports(
            tester,
            size: size,
            textScale: scale,
            server: ReportsApi()
              ..list = listWithDue({mandantId: 'William Gimenez'}),
          );
          expect(tester.takeException(), isNull);
          await tester.drag(
            find.byType(Scrollable).first,
            const Offset(0, -3000),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await tester.tap(find.byTooltip('Exporter'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
