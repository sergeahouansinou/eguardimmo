import 'dart:ui';

import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/shared/planche/planche.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import 'inspections_harness.dart';

void main() {
  setUpInspections();

  group('104 · Check-in', () {
    testWidgets('liste chargée : entrées seulement, avec statut et compteur', (
      tester,
    ) async {
      final (app, _) = await openInspections(tester, entriesRoute);
      expect(find.text('Check-in'), findsOneWidget);
      for (final text in [
        'Entrée',
        'Publié',
        '6 éléments',
        'Résidence Vallee',
        'Denise Pichon',
      ]) {
        expect(find.text(text), findsWidgets, reason: text);
      }
      expect(find.byType(PlancheEntityCard), findsOneWidget);
      final rows = callsOf(
        app,
        'GET',
      ).singleWhere((c) => c.path.endsWith('/reporting/inspections'));
      expect(rows.query!['kind'], 'entry');
    });

    testWidgets('aucun état des lieux : message centré, sans cadre', (
      tester,
    ) async {
      final server = InspectionsApi()..rows = 'reporting_inspections_none';
      await openInspections(tester, entriesRoute, server: server);
      expect(find.text('Aucun état des lieux trouvé'), findsOneWidget);
      expect(
        find.text('Changez de filtre ou créez un état des lieux d’entrée.'),
        findsOneWidget,
      );
      expect(find.byType(PlancheEntityCard), findsNothing);
    });

    testWidgets('lecture en échec : message puis Réessayer', (tester) async {
      final server = InspectionsApi()
        ..script['GET /reporting/inspections'] = [networkFailure()];
      await openInspections(tester, entriesRoute, server: server);
      expect(find.text('Chargement impossible'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.byType(PlancheEntityCard), findsOneWidget);
    });

    testWidgets('filtre de statut : « En cours » ne garde aucune entrée', (
      tester,
    ) async {
      await openInspections(tester, entriesRoute);
      await tester.tap(find.byTooltip('Filtrer par statut'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('En cours').last);
      await tester.pumpAndSettle();
      expect(find.byType(PlancheEntityCard), findsNothing);
      expect(find.text('Aucun état des lieux trouvé'), findsOneWidget);
    });

    testWidgets('toucher une carte ouvre la fiche', (tester) async {
      final (app, _) = await openInspections(tester, entriesRoute);
      await tester.tap(find.byType(PlancheEntityCard));
      await tester.pumpAndSettle();
      expect(app.router.current.name, detailRoute);
      expect((app.router.current.arguments! as ResourceArgs).id, entryId);
    });

    testWidgets('« + » ouvre la création, engrenage la configuration', (
      tester,
    ) async {
      final (app, _) = await openInspections(tester, entriesRoute);
      await tester.tap(find.byTooltip('Nouvel état des lieux'));
      await tester.pumpAndSettle();
      expect(app.router.current.name, newRoute);
      app.router.pop();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Configuration des états des lieux'));
      await tester.pumpAndSettle();
      expect(app.router.current.name, configRoute);
    });

    testWidgets('comptable : ni ajout ni configuration, aucune écriture', (
      tester,
    ) async {
      final server = InspectionsApi()..roles = 'agency/roles_accountant';
      final (app, _) = await openInspections(
        tester,
        entriesRoute,
        server: server,
      );
      expect(find.byTooltip('Nouvel état des lieux'), findsNothing);
      expect(find.byTooltip('Configuration des états des lieux'), findsNothing);
      expect(callsOf(app, 'POST'), isEmpty);
    });
  });

  group('105 · Check-out', () {
    testWidgets('liste des sorties, une par statut', (tester) async {
      final (app, _) = await openInspections(tester, exitsRoute);
      expect(find.text('Check-out'), findsOneWidget);
      expect(find.byType(PlancheEntityCard), findsNWidgets(2));
      expect(find.text('Sortie'), findsWidgets);
      expect(find.text('En cours'), findsWidgets);
      expect(find.text('Enregistré'), findsWidgets);
      final rows = callsOf(
        app,
        'GET',
      ).singleWhere((c) => c.path.endsWith('/reporting/inspections'));
      expect(rows.query!['kind'], 'exit');
    });

    testWidgets('« + » propose la sortie et ouvre la création', (tester) async {
      final (app, _) = await openInspections(tester, exitsRoute);
      await tester.tap(find.byTooltip('Nouvel état des lieux de sortie'));
      await tester.pumpAndSettle();
      expect(app.router.current.name, newRoute);
    });

    testWidgets('aucune sortie : message d’invitation', (tester) async {
      final server = InspectionsApi()..rows = 'reporting_inspections_none';
      await openInspections(tester, exitsRoute, server: server);
      expect(
        find.text('Changez de filtre ou créez un état des lieux de sortie.'),
        findsOneWidget,
      );
    });
  });

  for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (320.0, 2.0)]) {
    testWidgets('sans débordement à ${width.toInt()} px, texte ×$scale', (
      tester,
    ) async {
      for (final route in [entriesRoute, exitsRoute]) {
        await openInspections(
          tester,
          route,
          size: Size(width, 1600),
          textScale: scale,
        );
        expect(tester.takeException(), isNull, reason: route);
      }
    });
  }
}
