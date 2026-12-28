import 'package:eguardimmo/features/agency/money/charges/charges_route_names.dart';
import 'package:eguardimmo/features/agency/money/money_route_names.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/fakes.dart';
import '../../../../../helpers/wheel.dart';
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

  group('nouvelle régularisation', () {
    Future<void> pickDate(WidgetTester tester, String text) async {
      await tester.tap(find.text('Choisir une date').first);
      await tester.pumpAndSettle();
      final [day, month, year] = [
        for (final part in text.split('/')) int.parse(part),
      ];
      await pickOnWheel(tester, DateTime(year, month, day));
    }

    Future<void> chooseTenant(WidgetTester tester) async {
      await tester.enterText(find.byType(TextField).first, 'Cam');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      await tapText(tester, 'Camille Hernandez');
    }

    Future<void> fillPeriod(
      WidgetTester tester, {
      String from = '01/01/2025',
      String to = '31/12/2025',
    }) async {
      await pickDate(tester, from);
      await pickDate(tester, to);
    }

    testWidgets(
      'écran vide : étapes, champs obligatoires signalés, aucun envoi',
      (tester) async {
        final (app, _) = await openCharges(tester, ChargesRoutes.exerciseNew);
        expect(tester.takeException(), isNull);
        expect(find.text('Nouvelle régularisation'), findsOneWidget);
        expect(find.text('1. Locataire'), findsOneWidget);
        expect(find.text('2. Bail'), findsOneWidget);
        expect(find.text('Sélectionnez d’abord un locataire'), findsOneWidget);
        expect(find.text('3. Période de régularisation'), findsOneWidget);
        await tapButton(tester, 'Calculer l’aperçu');
        expect(
          find.text('Indiquez le début et la fin de la période.'),
          findsOneWidget,
        );
        expect(app.api.calls.where((c) => c.method == 'POST'), isEmpty);
      },
    );

    testWidgets('recherche sans résultat', (tester) async {
      final server = ChargesApi()..parties = pageOf([]);
      await openCharges(tester, ChargesRoutes.exerciseNew, server: server);
      await tester.enterText(find.byType(TextField).first, 'Zz');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('Aucun locataire trouvé'), findsOneWidget);
    });

    testWidgets('locataire choisi : son bail est retenu, changement possible', (
      tester,
    ) async {
      await openCharges(tester, ChargesRoutes.exerciseNew);
      await chooseTenant(tester);
      expect(find.text('Résidence Roy · Apt 3B'), findsOneWidget);
      expect(find.byTooltip('Changer de locataire'), findsOneWidget);
      await tester.tap(find.byTooltip('Changer de locataire'));
      await tester.pumpAndSettle();
      expect(find.text('Sélectionnez d’abord un locataire'), findsOneWidget);
    });

    testWidgets('locataire sans bail : message', (tester) async {
      final server = ChargesApi()
        ..tenancies = {
          'data': [tenancyJson(leases: <Map<String, Object?>>[])],
        };
      await openCharges(tester, ChargesRoutes.exerciseNew, server: server);
      await chooseTenant(tester);
      expect(find.text('Aucun bail pour ce locataire'), findsOneWidget);
    });

    testWidgets('fin avant le début : erreur, aucun envoi', (tester) async {
      final (app, _) = await openCharges(tester, ChargesRoutes.exerciseNew);
      await chooseTenant(tester);
      await fillPeriod(tester, from: '31/12/2025', to: '01/01/2025');
      await tapButton(tester, 'Calculer l’aperçu');
      expect(
        find.text('La fin doit être postérieure au début.'),
        findsOneWidget,
      );
      expect(app.api.calls.where((c) => c.method == 'POST'), isEmpty);
    });

    testWidgets('aperçu : calcul de l’exercice du bien, puis émission', (
      tester,
    ) async {
      final (app, _) = await openCharges(tester, ChargesRoutes.exerciseNew);
      await chooseTenant(tester);
      await fillPeriod(tester);
      await tapButton(tester, 'Calculer l’aperçu');
      expect(tester.takeException(), isNull);
      final compute = app.api.calls.singleWhere(
        (c) => c.path.endsWith('/compute'),
      );
      expect(compute.headers!['Idempotency-Key'], isNotEmpty);
      expect(find.text('Aperçu'), findsOneWidget);
      expect(find.text('Complément'), findsOneWidget);
      expect(find.textContaining('365 jours d’occupation'), findsOneWidget);
      expect(
        find.text(
          'Aucun poste de charges n’est saisi pour cet exercice : les charges réelles sont à zéro. Saisissez les postes avant d’émettre.',
        ),
        findsNothing,
      );
      await tapButton(tester, 'Finaliser la régularisation');
      expect(app.api.calls.where((c) => c.path.endsWith('/issue')), isEmpty);
      await _tapSheetButton(tester, 'Finaliser');
      final issue = app.api.calls.singleWhere((c) => c.path.endsWith('/issue'));
      expect(issue.headers!['Idempotency-Key'], isNotEmpty);
      expect(find.text('Voir le décompte'), findsOneWidget);
    });

    testWidgets('exercice sans poste : avertissement et accès à la saisie', (
      tester,
    ) async {
      final server = ChargesApi();
      server.script['POST /charges/exercises/$exerciseId/compute'] = [
        {
          'data': exerciseViewJson(
            status: 'computed',
            computed: true,
            withItems: false,
            statements: [statementSummaryJson(balance: 0)],
          ),
        },
      ];
      await openCharges(tester, ChargesRoutes.exerciseNew, server: server);
      await chooseTenant(tester);
      await fillPeriod(tester);
      await tapButton(tester, 'Calculer l’aperçu');
      expect(find.textContaining('Aucun poste de charges'), findsOneWidget);
      expect(find.text('Équilibré'), findsOneWidget);
      await tapText(tester, 'Saisir les postes');
      expect(find.text('Eau froide'), findsWidgets);
    });

    testWidgets('bail absent de l’exercice : motif d’exclusion affiché', (
      tester,
    ) async {
      final server = ChargesApi();
      server.script['POST /charges/exercises/$exerciseId/compute'] = [
        {
          'data': {
            ...exerciseViewJson(status: 'computed', computed: true),
            'excluded_leases': [
              {'lease_id': leaseId, 'reason': 'flat_rate'},
            ],
          },
        },
      ];
      await openCharges(tester, ChargesRoutes.exerciseNew, server: server);
      await chooseTenant(tester);
      await fillPeriod(tester);
      await tapButton(tester, 'Calculer l’aperçu');
      expect(find.text('Finaliser la régularisation'), findsNothing);
      expect(find.textContaining('forfait'), findsOneWidget);
    });

    testWidgets('le comptable calcule l’aperçu mais ne peut pas émettre', (
      tester,
    ) async {
      final server = ChargesApi()..roles = 'agency/roles_accountant';
      await openCharges(tester, ChargesRoutes.exerciseNew, server: server);
      await chooseTenant(tester);
      await fillPeriod(tester);
      await tapButton(tester, 'Calculer l’aperçu');
      expect(find.text('Aperçu'), findsOneWidget);
      expect(find.text('Finaliser la régularisation'), findsNothing);
    });

    testWidgets('prescription : confirmation exigée avant le calcul', (
      tester,
    ) async {
      final (app, _) = await openCharges(tester, ChargesRoutes.exerciseNew);
      await chooseTenant(tester);
      await fillPeriod(tester, from: '01/01/2022', to: '31/12/2022');
      expect(
        find.text(
          'La fin de cet exercice date de plus de 3 ans : les charges sont prescrites sauf interruption.',
        ),
        findsOneWidget,
      );
      await tapButton(tester, 'Calculer l’aperçu');
      expect(
        find.text('Confirmez en connaissance de la prescription.'),
        findsOneWidget,
      );
      expect(app.api.calls.where((c) => c.method == 'POST'), isEmpty);
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();
      await tapButton(tester, 'Calculer l’aperçu');
      expect(app.api.calls.where((c) => c.method == 'POST'), isNotEmpty);
    });

    testWidgets('calcul refusé : message du serveur affiché', (tester) async {
      final server = ChargesApi();
      server.script['POST /charges/exercises/$exerciseId/compute'] = [
        refusal(409, 'charge_exercise_locked', 'Exercice déjà émis.'),
      ];
      await openCharges(tester, ChargesRoutes.exerciseNew, server: server);
      await chooseTenant(tester);
      await fillPeriod(tester);
      await tapButton(tester, 'Calculer l’aperçu');
      expect(find.text('Exercice déjà émis.'), findsOneWidget);
      expect(find.text('Finaliser la régularisation'), findsNothing);
    });

    testWidgets('320 px et texte à 200 % : aucun débordement', (tester) async {
      await openCharges(
        tester,
        ChargesRoutes.exerciseNew,
        size: const Size(320, 700),
        textScale: 2,
      );
      await chooseTenant(tester);
      expect(tester.takeException(), isNull);
    });
  });

  group('décomptes', () {
    testWidgets('fiche : en-tête, statut, actions et charges à 320 px', (
      tester,
    ) async {
      await openCharges(
        tester,
        ChargesRoutes.statement,
        arguments: args(statementId),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Locataire'), findsNothing);
      expect(find.text('Période'), findsOneWidget);
      expect(find.text('Décompte'), findsOneWidget);
      expect(find.textContaining('DEC-2025-0001'), findsOneWidget);
      expect(find.text('Provisions'), findsWidgets);
      expect(find.text('Charges réelles'), findsWidgets);
      expect(find.text('Solde'), findsOneWidget);
      expect(
        find.text(
          'Le locataire doit un complément, réglé par une échéance séparée (quittance).',
        ),
        findsOneWidget,
      );
      expect(find.text('Statut'), findsOneWidget);
      expect(find.textContaining('Décompte émis le'), findsOneWidget);
      expect(find.textContaining('Locataire notifié le'), findsOneWidget);
      expect(
        find.textContaining('Nouvelle provision suggérée'),
        findsOneWidget,
      );
      for (final label in [
        'Voir le décompte',
        'Plan 12 mois',
        'Rectifier',
        'Voir le PDF',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('Eau froide'), findsOneWidget);
      expect(find.text('Facture d’eau 2025'), findsOneWidget);
    });

    testWidgets('fiche à 200 % : aucun débordement', (tester) async {
      await openCharges(
        tester,
        ChargesRoutes.statement,
        arguments: args(statementId),
        size: const Size(320, 700),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('voir le décompte : détail des postes et solde', (
      tester,
    ) async {
      await openCharges(
        tester,
        ChargesRoutes.statement,
        arguments: args(statementId),
      );
      await tapButton(tester, 'Voir le décompte');
      expect(find.text('Décompte de régularisation'), findsOneWidget);
      expect(find.text('Montant du poste'), findsOneWidget);
      expect(find.text('Quote-part du locataire'), findsOneWidget);
      expect(find.text('Provisions appelées'), findsOneWidget);
      expect(find.text('Solde à régler'), findsOneWidget);
      expect(find.textContaining('pendant 6 mois'), findsOneWidget);
      await tester.tap(find.byTooltip('Fermer'));
      await tester.pumpAndSettle();
      expect(find.text('Décompte de régularisation'), findsNothing);
    });

    testWidgets('remboursement : texte et libellés adaptés', (tester) async {
      final server = ChargesApi()..statement = statementJson(balance: -4000);
      await openCharges(
        tester,
        ChargesRoutes.statement,
        arguments: args(statementId),
        server: server,
      );
      expect(find.text('Remboursement'), findsOneWidget);
      expect(
        find.text('L’agence doit un remboursement au locataire (avoir).'),
        findsOneWidget,
      );
    });

    testWidgets('plan 12 mois : motif obligatoire, puis POST avec clé', (
      tester,
    ) async {
      final (app, _) = await openCharges(
        tester,
        ChargesRoutes.statement,
        arguments: args(statementId),
      );
      await tapButton(tester, 'Plan 12 mois');
      expect(find.text('Fondement *'), findsOneWidget);
      await _tapSheetButton(tester, 'Enregistrer le plan');
      expect(
        find.text('Le motif doit contenir entre 3 et 255 caractères.'),
        findsOneWidget,
      );
      expect(
        app.api.calls.where((c) => c.path.endsWith('/installment-plan')),
        isEmpty,
      );
      await tapText(tester, 'Accord avec le locataire');
      await tester.enterText(
        find.byType(TextFormField).last,
        'Accord écrit du 3 mars',
      );
      await _tapSheetButton(tester, 'Enregistrer le plan');
      final post = app.api.calls.singleWhere(
        (c) => c.path.endsWith('/installment-plan'),
      );
      expect(post.body, {
        'basis': 'agreement',
        'reason': 'Accord écrit du 3 mars',
      });
      expect(post.headers!['Idempotency-Key'], isNotEmpty);
      expect(find.text('Plan en 12 mensualités enregistré'), findsWidgets);
      expect(find.text('Plan 12 mois'), findsNothing);
    });

    testWidgets('rectifier : motif obligatoire, POST puis nouvel exercice', (
      tester,
    ) async {
      final (app, _) = await openCharges(
        tester,
        ChargesRoutes.statement,
        arguments: args(statementId),
      );
      await tapButton(tester, 'Rectifier');
      expect(
        find.text(
          'Le décompte émis est remplacé par un nouveau calcul ; l’ancien reste consultable.',
        ),
        findsOneWidget,
      );
      await _tapSheetButton(tester, 'Rectifier le décompte');
      expect(
        find.text('Le motif doit contenir entre 3 et 255 caractères.'),
        findsOneWidget,
      );
      expect(app.api.calls.where((c) => c.path.endsWith('/rectify')), isEmpty);
      await tester.enterText(
        find.byType(TextFormField).last,
        'Facture de chauffage corrigée',
      );
      await _tapSheetButton(tester, 'Rectifier le décompte');
      final post = app.api.calls.singleWhere(
        (c) => c.path.endsWith('/rectify'),
      );
      expect(post.body, {'reason': 'Facture de chauffage corrigée'});
      expect(post.headers!['Idempotency-Key'], isNotEmpty);
      expect(find.text('Calculer'), findsOneWidget);
    });

    testWidgets('rectification refusée : message, fiche conservée', (
      tester,
    ) async {
      final server = ChargesApi();
      server.script['POST /charges/statements/$statementId/rectify'] = [
        refusal(409, 'charges_statement_superseded', 'Décompte déjà remplacé.'),
      ];
      await openCharges(
        tester,
        ChargesRoutes.statement,
        arguments: args(statementId),
        server: server,
      );
      await tapButton(tester, 'Rectifier');
      await tester.enterText(find.byType(TextFormField).last, 'Motif valable');
      await _tapSheetButton(tester, 'Rectifier le décompte');
      expect(find.text('Décompte déjà remplacé.'), findsWidgets);
      expect(find.text('Voir le décompte'), findsOneWidget);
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
      final (app, _) = await openCharges(
        tester,
        ChargesRoutes.statement,
        arguments: args(statementId),
        server: server,
      );
      expect(find.text('Reprendre l’émission'), findsOneWidget);
      expect(find.textContaining('PDF était indisponible'), findsOneWidget);
      expect(find.text('Locataire non notifié'), findsOneWidget);
      await tapButton(tester, 'Reprendre l’émission');
      expect(
        app.api.calls.where((c) => c.path.endsWith('/retry')),
        hasLength(1),
      );
    });

    testWidgets('le comptable ne voit ni plan ni rectification', (
      tester,
    ) async {
      final server = ChargesApi()..roles = 'agency/roles_accountant';
      await openCharges(
        tester,
        ChargesRoutes.statement,
        arguments: args(statementId),
        server: server,
      );
      expect(find.text('Voir le décompte'), findsOneWidget);
      expect(find.text('Plan 12 mois'), findsNothing);
      expect(find.text('Rectifier'), findsNothing);
    });

    testWidgets('décompte introuvable : message du serveur', (tester) async {
      final server = ChargesApi();
      server.script['GET /charges/statements/$statementId'] = [
        refusal(404, 'not_found', 'Décompte introuvable.'),
      ];
      await openCharges(
        tester,
        ChargesRoutes.statement,
        arguments: args(statementId),
        server: server,
      );
      expect(find.text('Décompte introuvable.'), findsOneWidget);
    });

    testWidgets('voir l’exercice : ouvre l’exercice du décompte', (
      tester,
    ) async {
      await openCharges(
        tester,
        ChargesRoutes.statement,
        arguments: args(statementId),
      );
      await tapButton(tester, 'Voir l’exercice');
      expect(find.text('Calculer'), findsOneWidget);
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
      expect(find.byTooltip('Nouvelle clé'), findsOneWidget);
    });

    testWidgets('sans bien désigné : choix du bien', (tester) async {
      await openCharges(tester, ChargesRoutes.keys);
      expect(tester.takeException(), isNull);
      expect(find.text('Résidence Roy'), findsWidgets);
    });

    testWidgets('choix du bien : échec du chargement avec réessai', (
      tester,
    ) async {
      final server = ChargesApi()
        ..script['GET /properties'] = List.filled(
          5,
          networkFailure(),
          growable: true,
        );
      await openCharges(tester, ChargesRoutes.keys, server: server);
      expect(find.text('Réessayer'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  });

  testWidgets('liste des régularisations, texte agrandi : aucun débordement', (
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
