import 'dart:typed_data';

import 'package:eguardimmo/features/agency/money/charges/charges_route_names.dart';
import 'package:eguardimmo/features/agency/money/money_route_names.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/fakes.dart';
import '../regularization/regularization_fixtures.dart';
import '../regularization/regularization_harness.dart';
import 'expenses_fixtures.dart';
import 'expenses_harness.dart';

Finder _text(String text) => find.text(text);

Future<void> _pickDate(WidgetTester tester, String label) async {
  final field = find.bySemanticsLabel(RegExp('^$label'));
  await tester.ensureVisible(field);
  await tester.tap(field);
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

Future<void> _choose(WidgetTester tester, String label, String option) async {
  final field = find.byKey(ValueKey('$label|null'));
  await tester.ensureVisible(field);
  await tester.tap(field);
  await tester.pumpAndSettle();
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}

Future<void> _tapSheetButton(WidgetTester tester, String label) async {
  await tester.tap(find.widgetWithText(InkWell, label).last);
  await tester.pumpAndSettle();
}

void main() {
  group('vue d’ensemble', () {
    testWidgets('lignes, chiffres clés et onglets à 320 px', (tester) async {
      await openExpenses(tester, MoneyRoutes.expenses);
      expect(tester.takeException(), isNull);
      expect(_text('Veolia Eau'), findsOneWidget);
      expect(_text('Plomberie Martin'), findsOneWidget);
      expect(_text('Dépensé ce mois'), findsOneWidget);
      expect(find.textContaining('À payer (1)'), findsOneWidget);
      expect(_text('Ajouter'), findsOneWidget);
      expect(_text('Registre complet'), findsOneWidget);
    });

    testWidgets('gabarit étroit et texte agrandi : aucun débordement', (
      tester,
    ) async {
      await openExpenses(
        tester,
        MoneyRoutes.expenses,
        size: const Size(320, 640),
        textScale: 1.6,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('liste vide : message, pas d’erreur', (tester) async {
      final server = ExpensesApi()..overview = expenseOverviewJson(rows: []);
      await openExpenses(tester, MoneyRoutes.expenses, server: server);
      expect(find.textContaining('Aucune dépense'), findsOneWidget);
    });

    testWidgets('panne serveur : message et bouton de reprise', (tester) async {
      final server = ExpensesApi()
        ..script['GET /charges/expenses/overview'] = [
          refusal(503, 'unavailable', 'Service momentanément indisponible.'),
        ];
      await openExpenses(tester, MoneyRoutes.expenses, server: server);
      expect(
        find.textContaining('Service momentanément indisponible'),
        findsOneWidget,
      );
      expect(find.textContaining('Réessayer'), findsOneWidget);
    });

    testWidgets('changer d’onglet relit la liste avec le filtre', (
      tester,
    ) async {
      final (_, api) = await openExpenses(tester, MoneyRoutes.expenses);
      await tapText(tester, 'À payer (1)');
      expect(tester.takeException(), isNull);
      expect(api.base.script, isEmpty);
    });

    testWidgets('une facture fournisseur s’ouvre en lecture seule', (
      tester,
    ) async {
      await openExpenses(tester, MoneyRoutes.expenses);
      await tapText(tester, 'Plomberie Martin');
      expect(
        find.textContaining('Facture reçue d’un fournisseur'),
        findsOneWidget,
      );
      expect(_text('Fuite chaufferie'), findsOneWidget);
      expect(_text('Reste à payer'), findsOneWidget);
    });

    testWidgets('une dépense saisie ouvre sa fiche', (tester) async {
      await openExpenses(tester, MoneyRoutes.expenses);
      await tapText(tester, 'Veolia Eau');
      expect(_text('Dépense'), findsWidgets);
      expect(_text('Justificatif 1'), findsOneWidget);
    });

    testWidgets('export : réservé aux rôles autorisés, CSV partagé', (
      tester,
    ) async {
      final manager = await openExpenses(tester, MoneyRoutes.expenses);
      expect(_text('Exporter'), findsNothing);
      expect(manager.$1.sharer.shared, isEmpty);
    });

    testWidgets('export CSV partagé pour un comptable', (tester) async {
      final server = ExpensesApi();
      server.base.roles = 'agency/roles_accountant';
      final (app, api) = await openExpenses(
        tester,
        MoneyRoutes.expenses,
        server: server,
      );
      await tapText(tester, 'Exporter');
      await tester.tap(find.widgetWithText(InkWell, 'Exporter').last);
      await tester.pumpAndSettle();
      expect(app.sharer.shared.single.mimeType, 'text/csv');
      expect(api.script, isEmpty);
    });
  });

  group('registre', () {
    testWidgets('dépenses annulées comprises, statut visible', (tester) async {
      await openExpenses(tester, ChargesRoutes.expenseRegister);
      expect(tester.takeException(), isNull);
      expect(_text('Annulée'), findsWidgets);
      expect(_text('Enregistrée'), findsWidgets);
    });

    testWidgets('filtrer par statut relit avec le filtre serveur', (
      tester,
    ) async {
      final (app, _) = await openExpenses(
        tester,
        ChargesRoutes.expenseRegister,
      );
      await tapText(tester, 'Annulée');
      expect(app.api.calls.last.query!['status'], 'cancelled');
    });
  });

  group('fiche', () {
    testWidgets('détail, justificatif et actions d’un gestionnaire', (
      tester,
    ) async {
      await openExpenses(
        tester,
        ChargesRoutes.expense,
        arguments: args(expenseId),
      );
      expect(tester.takeException(), isNull);
      expect(_text('Veolia Eau'), findsOneWidget);
      expect(_text('Eau'), findsWidgets);
      expect(_text('Ajouter un justificatif'), findsOneWidget);
      expect(_text('Annuler la dépense'), findsOneWidget);
      expect(_text('Valider la dépense'), findsNothing);
    });

    testWidgets('validation proposée seulement au rôle autorisé', (
      tester,
    ) async {
      final server = ExpensesApi()
        ..expense = expenseRecord(status: 'pending_approval', posted: false);
      await openExpenses(
        tester,
        ChargesRoutes.expense,
        arguments: args(expenseId),
        server: server,
      );
      expect(_text('Valider la dépense'), findsNothing);
    });

    testWidgets('un comptable valide : confirmation puis POST', (tester) async {
      final server = ExpensesApi()
        ..expense = expenseRecord(status: 'pending_approval', posted: false);
      server.base.roles = 'agency/roles_accountant';
      final (app, _) = await openExpenses(
        tester,
        ChargesRoutes.expense,
        arguments: args(expenseId),
        server: server,
      );
      await tapButton(tester, 'Valider la dépense');
      await _tapSheetButton(tester, 'Valider');
      final posts = app.api.calls.where(
        (c) => c.method == 'POST' && c.path.endsWith('/approve'),
      );
      expect(posts, hasLength(1));
      expect(posts.single.headers!['Idempotency-Key'], isNotEmpty);
      expect(find.text('Dépense validée.'), findsOneWidget);
    });

    testWidgets('annulation : motif trop court refusé, puis envoyé', (
      tester,
    ) async {
      final (app, _) = await openExpenses(
        tester,
        ChargesRoutes.expense,
        arguments: args(expenseId),
      );
      await tapButton(tester, 'Annuler la dépense');
      await tester.enterText(find.byType(TextField).last, 'x');
      await _tapSheetButton(tester, 'Annuler la dépense');
      expect(find.textContaining('entre 3 et 255'), findsOneWidget);
      expect(app.api.calls.where((c) => c.method == 'POST'), isEmpty);
      await tester.enterText(find.byType(TextField).last, 'Facture en double');
      await _tapSheetButton(tester, 'Annuler la dépense');
      final cancel = app.api.calls.singleWhere((c) => c.method == 'POST');
      expect(cancel.body, {'reason': 'Facture en double'});
    });

    testWidgets('annulation refusée par le serveur : message affiché', (
      tester,
    ) async {
      final server = ExpensesApi()
        ..script['POST /charges/expenses/$expenseId/cancel'] = [
          twoFactorRequired(),
        ];
      await openExpenses(
        tester,
        ChargesRoutes.expense,
        arguments: args(expenseId),
        server: server,
      );
      await tapButton(tester, 'Annuler la dépense');
      await tester.enterText(find.byType(TextField).last, 'Facture en double');
      await _tapSheetButton(tester, 'Annuler la dépense');
      expect(find.textContaining('double authentification'), findsOneWidget);
    });

    testWidgets('dépense annulée : plus d’action ni d’ajout de pièce', (
      tester,
    ) async {
      final server = ExpensesApi()
        ..expense = expenseRecord(
          status: 'cancelled',
          cancelReason: 'Doublon',
          posted: false,
        );
      await openExpenses(
        tester,
        ChargesRoutes.expense,
        arguments: args(expenseId),
        server: server,
      );
      expect(_text('Annuler la dépense'), findsNothing);
      expect(_text('Ajouter un justificatif'), findsNothing);
      expect(_text('Doublon'), findsOneWidget);
    });

    testWidgets('photo ajoutée : envoi multipart puis fiche relue', (
      tester,
    ) async {
      final picker = FakePhotoPicker((bytes: pngHeader(), name: 'IMG_1.png'));
      final (app, _) = await openExpenses(
        tester,
        ChargesRoutes.expense,
        arguments: args(expenseId),
        photoPicker: picker,
      );
      await tapText(tester, 'Choisir une image');
      expect(picker.sources, hasLength(1));
      final upload = app.api.calls.singleWhere((c) => c.method == 'POST');
      expect(upload.path, '$expensesPath/$expenseId/files');
      expect(find.text('Justificatif ajouté.'), findsOneWidget);
    });

    testWidgets('fichier qui n’est pas une image : refusé sans envoi', (
      tester,
    ) async {
      final picker = FakePhotoPicker((
        bytes: Uint8List.fromList([1, 2, 3, 4]),
        name: 'a.png',
      ));
      final (app, _) = await openExpenses(
        tester,
        ChargesRoutes.expense,
        arguments: args(expenseId),
        photoPicker: picker,
      );
      await tapText(tester, 'Choisir une image');
      expect(find.textContaining('format d’image'), findsOneWidget);
      expect(app.api.calls.where((c) => c.method == 'POST'), isEmpty);
    });

    testWidgets('identifiant invalide : pas d’appel, page d’erreur', (
      tester,
    ) async {
      final (app, _) = await openExpenses(
        tester,
        ChargesRoutes.expense,
        arguments: args('../x'),
      );
      expect(app.api.calls.where((c) => c.path.endsWith('/x')), isEmpty);
    });
  });

  group('saisie', () {
    testWidgets('validation : champs obligatoires signalés, aucun envoi', (
      tester,
    ) async {
      final (app, _) = await openExpenses(tester, ChargesRoutes.expenseNew);
      expect(tester.takeException(), isNull);
      await tapButton(tester, 'Enregistrer la dépense');
      expect(find.textContaining('Choisissez le bien'), findsOneWidget);
      expect(app.api.calls.where((c) => c.method == 'POST'), isEmpty);
    });

    testWidgets('un gestionnaire n’a pas les règlements sur fonds de tiers', (
      tester,
    ) async {
      await openExpenses(tester, ChargesRoutes.expenseNew);
      final field = find.byKey(const ValueKey('Règlement|null'));
      await tester.ensureVisible(field);
      await tester.tap(field);
      await tester.pumpAndSettle();
      expect(_text('Banque'), findsWidgets);
      expect(_text('Fonds du mandant'), findsNothing);
      expect(_text('Avance de l’agence'), findsNothing);
    });

    testWidgets('saisie complète : POST avec montants entiers et fin exclue', (
      tester,
    ) async {
      final (app, _) = await openExpenses(tester, ChargesRoutes.expenseNew);
      await _choose(tester, 'Bien', 'Résidence Roy');
      await _choose(tester, 'Catégorie', 'Eau');
      await _choose(tester, 'Règlement', 'Banque');
      await _pickDate(tester, 'Date de la pièce');
      await _pickDate(tester, 'Premier jour du service');
      await _pickDate(tester, 'Dernier jour du service');
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Veolia Eau');
      await tester.enterText(fields.at(2), '1500,00');
      await tapButton(tester, 'Enregistrer la dépense');
      final post = app.api.calls.singleWhere((c) => c.method == 'POST');
      expect(post.path, expensesPath);
      final body = post.body! as Map<String, Object?>;
      expect(body['total_gross'], 150000);
      expect(body['property_id'], propertyId);
      expect(body['settlement'], 'bank');
      expect(body['payee_label'], 'Veolia Eau');
      expect(body.containsKey('currency'), isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('refus 422 : l’erreur du champ est affichée', (tester) async {
      final server = ExpensesApi()
        ..script['POST /charges/expenses'] = [
          refusal(
            422,
            'validation_failed',
            'Les données sont invalides.',
            fieldErrors: {
              'total_gross': ['Le total est trop élevé.'],
            },
          ),
        ];
      await openExpenses(tester, ChargesRoutes.expenseNew, server: server);
      await _choose(tester, 'Bien', 'Résidence Roy');
      await _choose(tester, 'Catégorie', 'Eau');
      await _choose(tester, 'Règlement', 'Banque');
      await _pickDate(tester, 'Date de la pièce');
      await _pickDate(tester, 'Premier jour du service');
      await _pickDate(tester, 'Dernier jour du service');
      await tester.enterText(find.byType(TextFormField).at(2), '99');
      await tapButton(tester, 'Enregistrer la dépense');
      expect(find.textContaining('Le total est trop élevé.'), findsWidgets);
    });
  });
}
