import 'package:eguardimmo/features/agency/money/charges/charges_route_names.dart';
import 'package:eguardimmo/features/agency/money/money_route_names.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'regularization_fixtures.dart';
import 'regularization_harness.dart';

ChargesApi _server(List<Map<String, Object?>> rows) =>
    ChargesApi()..overview = overviewJson(rows: rows, total: rows.length);

void main() {
  group('liste des régularisations', () {
    testWidgets('contenu, indicateurs et ligne à 320 px', (tester) async {
      await openCharges(tester, MoneyRoutes.exercises);
      expect(tester.takeException(), isNull);
      expect(find.text('Régularisation des charges'), findsOneWidget);
      expect(find.text('À réclamer'), findsOneWidget);
      expect(find.text('À rembourser'), findsOneWidget);
      expect(find.text('Résidence Roy · Apt 3B'), findsOneWidget);
      expect(find.text('Camille Hernandez'), findsOneWidget);
      expect(find.text('Complément'), findsOneWidget);
      expect(find.text('Émis'), findsOneWidget);
      expect(find.text('Solde :'), findsOneWidget);
      expect(find.text('1 janv. 2025 → 31 déc. 2025'), findsOneWidget);
    });

    testWidgets('texte agrandi à 200 % : aucun débordement', (tester) async {
      await openCharges(
        tester,
        MoneyRoutes.exercises,
        size: const Size(320, 700),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('liste vide : message centré', (tester) async {
      await openCharges(tester, MoneyRoutes.exercises, server: _server([]));
      expect(find.text('Aucune régularisation de charges'), findsOneWidget);
      expect(
        find.text('Modifiez votre recherche ou vos filtres.'),
        findsOneWidget,
      );
    });

    testWidgets('échec du chargement : message et nouvel essai', (
      tester,
    ) async {
      final server = ChargesApi();
      server.script['GET /charges/statements/overview'] = [
        refusal(503, 'unavailable', 'Service indisponible.'),
      ];
      await openCharges(tester, MoneyRoutes.exercises, server: server);
      expect(find.text('Service indisponible.'), findsOneWidget);
      await tapText(tester, 'Réessayer');
      expect(find.text('Camille Hernandez'), findsOneWidget);
    });

    testWidgets('statut « À émettre » : onglet des brouillons demandé', (
      tester,
    ) async {
      final server = _server([
        overviewRowJson(),
        overviewRowJson(
          id: failedStatementId,
          state: 'draft',
          status: 'computed',
        ),
      ]);
      final (app, _) = await openCharges(
        tester,
        MoneyRoutes.exercises,
        server: server,
      );
      await tester.tap(find.byTooltip('Filtrer par statut'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('À émettre').last);
      await tester.pumpAndSettle();
      final overviews = app.api.calls.where(
        (c) => c.path.endsWith('/statements/overview'),
      );
      expect(overviews.last.query!['tab'], 'draft');
      expect(find.text('À émettre'), findsWidgets);
      expect(find.text('Émis'), findsNothing);
    });

    testWidgets('recherche : texte transmis au serveur', (tester) async {
      final (app, _) = await openCharges(tester, MoneyRoutes.exercises);
      await tester.enterText(find.byType(TextField).first, 'Hernandez');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      final overviews = app.api.calls.where(
        (c) => c.path.endsWith('/statements/overview'),
      );
      expect(overviews.last.query!['q'], 'Hernandez');
    });

    testWidgets(
      'filtres : le résultat masque les lignes, réinitialiser les rend',
      (tester) async {
        await openCharges(tester, MoneyRoutes.exercises);
        await tester.tap(find.byTooltip('Filtres'));
        await tester.pumpAndSettle();
        expect(find.text('Filtrer les régularisations'), findsOneWidget);
        expect(find.text('Résultat'), findsOneWidget);
        expect(find.text('Exercice'), findsOneWidget);
        await tapText(tester, 'Rembours.');
        expect(find.text('Camille Hernandez'), findsNothing);
        expect(find.text('Aucune régularisation de charges'), findsOneWidget);
        await tapText(tester, 'Réinitialiser');
        expect(find.text('Camille Hernandez'), findsOneWidget);
        await tapText(tester, 'Appliquer');
        expect(find.text('Filtrer les régularisations'), findsNothing);
      },
    );

    testWidgets('ligne : ouvre la fiche du décompte', (tester) async {
      await openCharges(tester, MoneyRoutes.exercises);
      await tapText(tester, 'Camille Hernandez');
      expect(tester.takeException(), isNull);
      expect(find.text('Voir le décompte'), findsOneWidget);
      expect(find.text('Camille Hernandez'), findsWidgets);
    });

    testWidgets('bouton « Nouvelle régularisation » ouvre le formulaire', (
      tester,
    ) async {
      await openCharges(tester, MoneyRoutes.exercises);
      await tester.tap(find.byTooltip('Nouvelle régularisation'));
      await tester.pumpAndSettle();
      expect(find.text('1. Locataire'), findsOneWidget);
    });

    testWidgets('exercices : accessibles depuis la liste', (tester) async {
      await openCharges(tester, MoneyRoutes.exercises);
      await tester.tap(find.byTooltip('Exercices de régularisation'));
      await tester.pumpAndSettle();
      expect(find.text('Clés de répartition'), findsOneWidget);
      expect(find.text('Résidence Roy'), findsWidgets);
    });

    testWidgets('route des exercices ouverte directement', (tester) async {
      await openCharges(tester, ChargesRoutes.statements);
      expect(tester.takeException(), isNull);
      expect(find.text('Exercices de régularisation'), findsWidgets);
    });
  });
}
