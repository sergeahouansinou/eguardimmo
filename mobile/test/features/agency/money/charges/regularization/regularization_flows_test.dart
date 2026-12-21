import 'package:eguardimmo/features/agency/money/charges/charges_route_names.dart';
import 'package:eguardimmo/features/agency/money/money_route_names.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'regularization_fixtures.dart';
import 'regularization_harness.dart';

Future<void> _tapSheetButton(WidgetTester tester, String label) async {
  await tester.tap(find.widgetWithText(InkWell, label).last);
  await tester.pumpAndSettle();
}

void main() {
  group('fiche d’exercice', () {
    testWidgets('actions d’un exercice en brouillon, sans débordement', (
      tester,
    ) async {
      await openCharges(
        tester,
        ChargesRoutes.exercise,
        arguments: args(exerciseId),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Eau froide'), findsWidgets);
      expect(find.text('Calculer'), findsOneWidget);
      expect(find.text('Modifier les postes'), findsOneWidget);
      expect(find.text('Abandonner l’exercice'), findsOneWidget);
      expect(find.text('Émettre les décomptes'), findsNothing);
    });

    testWidgets('calcul : confirmation, POST avec clé, message de succès', (
      tester,
    ) async {
      final (app, _) = await openCharges(
        tester,
        ChargesRoutes.exercise,
        arguments: args(exerciseId),
      );
      await tapButton(tester, 'Calculer');
      await _tapSheetButton(tester, 'Calculer');
      final posts = app.api.calls.where((c) => c.method == 'POST').toList();
      expect(posts.single.path, endsWith('/compute'));
      expect(posts.single.headers!['Idempotency-Key'], isNotEmpty);
      expect(find.text('Décomptes calculés.'), findsOneWidget);
      expect(find.text('Émettre les décomptes'), findsOneWidget);
    });

    testWidgets('abandon : rien n’est envoyé avant la confirmation', (
      tester,
    ) async {
      final (app, _) = await openCharges(
        tester,
        ChargesRoutes.exercise,
        arguments: args(exerciseId),
      );
      await tapButton(tester, 'Abandonner l’exercice');
      expect(app.api.calls.where((c) => c.method != 'GET'), isEmpty);
      await _tapSheetButton(tester, 'Abandonner l’exercice');
      expect(
        app.api.calls.where((c) => c.path.endsWith('/discard')),
        hasLength(1),
      );
    });

    testWidgets('émission refusée pour prescription : accusé demandé', (
      tester,
    ) async {
      final server = ChargesApi()
        ..exerciseView = exerciseViewJson(
          status: 'computed',
          computed: true,
          statements: [statementSummaryJson()],
        );
      server.script['POST /charges/exercises/$exerciseId/issue'] = [
        refusal(
          422,
          'charges_prescription_ack_required',
          'La fin de cet exercice date de plus de 3 ans.',
        ),
      ];
      final (app, _) = await openCharges(
        tester,
        ChargesRoutes.exercise,
        arguments: args(exerciseId),
        server: server,
      );
      await tapButton(tester, 'Émettre les décomptes');
      await _tapSheetButton(tester, 'Émettre');
      expect(find.textContaining('plus de 3 ans'), findsWidgets);
      expect(
        app.api.calls.where((c) => c.path.endsWith('/issue')),
        hasLength(1),
      );
    });

    testWidgets('le comptable ne peut pas émettre', (tester) async {
      final server = ChargesApi()
        ..roles = 'agency/roles_accountant'
        ..exerciseView = exerciseViewJson(
          status: 'computed',
          computed: true,
          statements: [statementSummaryJson()],
        );
      await openCharges(
        tester,
        ChargesRoutes.exercise,
        arguments: args(exerciseId),
        server: server,
      );
      expect(find.text('Émettre les décomptes'), findsNothing);
    });

    testWidgets('export CSV des décomptes partagé', (tester) async {
      final server = ChargesApi()
        ..roles = 'agency/roles_accountant'
        ..exerciseView = exerciseViewJson(
          status: 'issued',
          computed: true,
          issued: true,
          statements: [statementSummaryJson(status: 'issued')],
        );
      final (app, _) = await openCharges(
        tester,
        ChargesRoutes.exercise,
        arguments: args(exerciseId),
        server: server,
      );
      await tapButton(tester, 'Exporter en CSV');
      expect(app.sharer.shared.single.mimeType, 'text/csv');
    });

    testWidgets('identifiant invalide : page d’erreur, aucune lecture', (
      tester,
    ) async {
      final (app, _) = await openCharges(
        tester,
        ChargesRoutes.exercise,
        arguments: args('../x'),
      );
      expect(app.api.calls.where((c) => c.path.endsWith('/x')), isEmpty);
    });
  });

  group('création d’un exercice', () {
    testWidgets('champs obligatoires signalés, aucun envoi', (tester) async {
      final (app, _) = await openCharges(tester, ChargesRoutes.exerciseNew);
      expect(tester.takeException(), isNull);
      await tapButton(tester, 'Créer l’exercice');
      expect(find.textContaining('Choisissez le bien'), findsOneWidget);
      expect(app.api.calls.where((c) => c.method == 'POST'), isEmpty);
    });
  });

  group('décomptes', () {
    testWidgets('vue d’ensemble puis fiche d’un décompte à 320 px', (
      tester,
    ) async {
      await openCharges(tester, ChargesRoutes.statements);
      expect(tester.takeException(), isNull);
      expect(find.text('Camille Hernandez'), findsOneWidget);
      await tapText(tester, 'Camille Hernandez');
      expect(tester.takeException(), isNull);
      expect(find.text('Voir le PDF'), findsOneWidget);
      expect(find.text('Facture d’eau 2025'), findsOneWidget);
    });

    testWidgets('échéancier : motif obligatoire puis PATCH-free POST', (
      tester,
    ) async {
      final (app, _) = await openCharges(
        tester,
        ChargesRoutes.statement,
        arguments: args(statementId),
      );
      await tapButton(tester, 'Échelonner le solde');
      await _tapSheetButton(tester, 'Enregistrer l’échéancier');
      expect(find.textContaining('Indiquez un motif'), findsOneWidget);
      expect(
        app.api.calls.where((c) => c.path.endsWith('/installment-plan')),
        isEmpty,
      );
      await tester.enterText(
        find.byType(TextFormField).last,
        'Accord écrit du 3 mars',
      );
      await _tapSheetButton(tester, 'Enregistrer l’échéancier');
      final post = app.api.calls.singleWhere(
        (c) => c.path.endsWith('/installment-plan'),
      );
      expect((post.body! as Map)['reason'], 'Accord écrit du 3 mars');
      expect(post.headers!['Idempotency-Key'], isNotEmpty);
    });

    testWidgets('partage d’un justificatif au locataire : PATCH avec clé', (
      tester,
    ) async {
      final (app, _) = await openCharges(
        tester,
        ChargesRoutes.statement,
        arguments: args(statementId),
      );
      await tester.ensureVisible(find.byType(SwitchListTile));
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      final patch = app.api.calls.singleWhere((c) => c.method == 'PATCH');
      expect(patch.path, contains('/files/'));
      expect(patch.body, {'tenant_visible': true});
      expect(patch.headers!['Idempotency-Key'], isNotEmpty);
    });

    testWidgets('décompte en échec : reprise de l’émission proposée', (
      tester,
    ) async {
      final server = ChargesApi()
        ..statement = statementJson(
          status: 'failed',
          failureReason: 'charges_pdf_unavailable',
        );
      await openCharges(
        tester,
        ChargesRoutes.statement,
        arguments: args(statementId),
        server: server,
      );
      expect(find.text('Reprendre l’émission'), findsOneWidget);
      expect(find.textContaining('PDF était indisponible'), findsOneWidget);
    });
  });

  group('clés de répartition', () {
    testWidgets('liste des clés d’un bien à 320 px', (tester) async {
      await openCharges(
        tester,
        ChargesRoutes.keys,
        arguments: args(propertyId),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Tantièmes d’eau'), findsWidgets);
      expect(find.text('Nouvelle clé'), findsOneWidget);
    });

    testWidgets('sans bien désigné : choix du bien', (tester) async {
      await openCharges(tester, ChargesRoutes.keys);
      expect(tester.takeException(), isNull);
      expect(find.text('Résidence Roy'), findsWidgets);
    });
  });

  testWidgets('liste des exercices, texte agrandi : aucun débordement', (
    tester,
  ) async {
    await openCharges(
      tester,
      MoneyRoutes.exercises,
      size: const Size(320, 700),
      textScale: 1.3,
    );
    expect(tester.takeException(), isNull);
  });
}
