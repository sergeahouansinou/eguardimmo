import 'package:eguardimmo/features/agency/money/charges/charges_route_names.dart';
import 'package:eguardimmo/features/agency/money/money_route_names.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/wheel.dart';
import '../../select_helper.dart';
import '../regularization/regularization_fixtures.dart';
import '../regularization/regularization_harness.dart';
import 'expenses_fixtures.dart';
import 'expenses_harness.dart';

Future<void> _openFilters(WidgetTester tester) async {
  await tester.tap(
    find.byWidgetPredicate(
      (widget) =>
          widget is Tooltip &&
          (widget.message ?? '').startsWith('Filtrer les dépenses'),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _pickDay(WidgetTester tester, String label, String day) async {
  await tester.tap(find.bySemanticsLabel(RegExp('^$label :')).last);
  await tester.pumpAndSettle();
  final shown = wheelDate(tester);
  await pickOnWheel(tester, DateTime(shown.year, shown.month, int.parse(day)));
}

void main() {
  group('contenu', () {
    testWidgets('registre : catégorie, bénéficiaire, montant, statut', (
      tester,
    ) async {
      await openExpenses(tester, MoneyRoutes.expenses);
      expect(tester.takeException(), isNull);
      expect(find.text('Dépenses'), findsOneWidget);
      expect(find.text('Rechercher une dépense…'), findsOneWidget);
      expect(find.textContaining('2 dépenses · '), findsOneWidget);
      expect(find.textContaining('Résidence Roy · Veolia Eau'), findsWidgets);
      expect(find.textContaining(RegExp(r'1\D500,00')), findsWidgets);
      expect(find.text('Enregistrée'), findsOneWidget);
      expect(find.text('Annulée'), findsOneWidget);
      expect(find.textContaining(RegExp(r'dont 1\D200,00')), findsWidgets);
      expect(find.text('Réf. F-2025-118'), findsWidgets);
      expect(find.text('Initialiser le filtre'), findsNothing);
    });

    testWidgets('le total ne compte pas la dépense annulée', (tester) async {
      await openExpenses(tester, MoneyRoutes.expenses);
      final summary = find.textContaining('2 dépenses · ');
      expect(tester.widget<Text>(summary).data, matches(RegExp(r'1\D500,00')));
    });

    testWidgets('l’ancienne route du registre ouvre le même écran', (
      tester,
    ) async {
      await openExpenses(tester, ChargesRoutes.expenseRegister);
      expect(find.text('Dépenses'), findsOneWidget);
      expect(find.textContaining('2 dépenses · '), findsOneWidget);
    });

    testWidgets('320 px et texte à 200 % : aucun débordement', (tester) async {
      await openExpenses(
        tester,
        MoneyRoutes.expenses,
        size: const Size(320, 640),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      await _openFilters(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Appliquer les filtres'), findsOneWidget);
    });

    testWidgets('liste vide : message, pas d’erreur', (tester) async {
      final server = ExpensesApi()..register = pageOf([]);
      await openExpenses(tester, MoneyRoutes.expenses, server: server);
      expect(find.text('Aucune dépense enregistrée'), findsOneWidget);
      expect(find.textContaining('0 dépense · '), findsOneWidget);
    });

    testWidgets('panne serveur : message puis reprise', (tester) async {
      final server = ExpensesApi()
        ..script['GET /charges/expenses'] = [
          refusal(503, 'unavailable', 'Service momentanément indisponible.'),
        ];
      await openExpenses(tester, MoneyRoutes.expenses, server: server);
      expect(
        find.textContaining('Service momentanément indisponible'),
        findsOneWidget,
      );
      await tapText(tester, 'Réessayer');
      expect(find.textContaining('2 dépenses · '), findsOneWidget);
    });

    testWidgets('sans droit d’écriture : ni ajout ni annulation', (
      tester,
    ) async {
      final server = ExpensesApi()..readOnly = true;
      await openExpenses(tester, MoneyRoutes.expenses, server: server);
      expect(find.byTooltip('Nouvelle dépense'), findsNothing);
      expect(find.byTooltip('Annuler la dépense'), findsNothing);
      expect(find.byTooltip('Modifier la dépense'), findsNothing);
      expect(find.text('Veolia Eau'), findsNothing);
      expect(find.textContaining('Résidence Roy · Veolia Eau'), findsWidgets);
    });
  });

  group('recherche et filtres', () {
    testWidgets('recherche sans résultat, puis réinitialisation', (
      tester,
    ) async {
      await openExpenses(tester, MoneyRoutes.expenses);
      await tester.enterText(find.byType(TextField), 'introuvable');
      await tester.pumpAndSettle();
      expect(find.text('Aucune dépense trouvée'), findsOneWidget);
      expect(
        find.text('Modifiez votre recherche ou vos filtres.'),
        findsOneWidget,
      );
      await tapText(tester, 'Initialiser le filtre');
      expect(find.textContaining('2 dépenses · '), findsOneWidget);
      expect(find.text('Initialiser le filtre'), findsNothing);
    });

    testWidgets('la recherche ne rappelle pas le serveur', (tester) async {
      final (app, _) = await openExpenses(tester, MoneyRoutes.expenses);
      final before = app.api.calls.length;
      await tester.enterText(find.byType(TextField), 'Veolia');
      await tester.pumpAndSettle();
      expect(app.api.calls.length, before);
      expect(find.textContaining('2 dépenses · '), findsOneWidget);
    });

    testWidgets('statut et règlement partent au serveur, le badge compte', (
      tester,
    ) async {
      final (app, _) = await openExpenses(tester, MoneyRoutes.expenses);
      await _openFilters(tester);
      await tapText(tester, 'Annulées');
      await choose(tester, 'Règlement', 'Avance sur fonds propres');
      await choose(tester, 'Bien', 'Résidence Roy');
      await tapText(tester, 'Appliquer les filtres');
      final query = app.api.calls.last.query!;
      expect(query['status'], 'cancelled');
      expect(query['settlement'], 'own_funds_advance');
      expect(query['property_id'], propertyId);
      expect(find.byTooltip('Filtrer les dépenses, 3 actifs'), findsOneWidget);
      expect(find.text('Initialiser le filtre'), findsOneWidget);
    });

    testWidgets('« Réinitialiser » dans la feuille retire les filtres', (
      tester,
    ) async {
      final (app, _) = await openExpenses(tester, MoneyRoutes.expenses);
      await _openFilters(tester);
      await tapText(tester, 'Enregistrées');
      await tapText(tester, 'Appliquer les filtres');
      expect(app.api.calls.last.query!['status'], 'recorded');
      await _openFilters(tester);
      await tapText(tester, 'Réinitialiser');
      expect(app.api.calls.last.query!.containsKey('status'), isFalse);
      expect(find.byTooltip('Filtrer les dépenses'), findsOneWidget);
    });

    testWidgets('période inversée : message et application bloquée', (
      tester,
    ) async {
      final (app, _) = await openExpenses(tester, MoneyRoutes.expenses);
      await _openFilters(tester);
      await _pickDay(tester, 'Du', '28');
      await _pickDay(tester, 'Au', '3');
      expect(
        find.text('La date de début doit être antérieure à la date de fin.'),
        findsOneWidget,
      );
      final calls = app.api.calls.length;
      await tapText(tester, 'Appliquer les filtres');
      expect(app.api.calls.length, calls);
      expect(find.text('Appliquer les filtres'), findsOneWidget);
    });

    testWidgets('tri par montant : l’ordre change sans nouvel appel', (
      tester,
    ) async {
      final server = ExpensesApi()
        ..register = pageOf([
          expenseRecord(total: 10000, recoverable: 0),
          expenseRecord(id: newExpenseId, total: 90000, recoverable: 0),
        ]);
      await openExpenses(tester, MoneyRoutes.expenses, server: server);
      await _openFilters(tester);
      await tapText(tester, 'Montant');
      await tapText(tester, 'Appliquer les filtres');
      final first = tester.getTopLeft(find.textContaining('900,00').first).dy;
      final second = tester.getTopLeft(find.textContaining('100,00').first).dy;
      expect(first, lessThan(second));
    });
  });

  group('actions', () {
    testWidgets('le bouton d’ajout ouvre la saisie', (tester) async {
      await openExpenses(tester, MoneyRoutes.expenses);
      await tester.tap(find.byTooltip('Nouvelle dépense'));
      await tester.pumpAndSettle();
      expect(find.text('Nouvelle dépense'), findsOneWidget);
      expect(find.text('Enregistrer la dépense'), findsOneWidget);
    });

    testWidgets('modifier et toucher la carte ouvrent la fiche', (
      tester,
    ) async {
      await openExpenses(tester, MoneyRoutes.expenses);
      await tester.tap(find.byTooltip('Modifier la dépense'));
      await tester.pumpAndSettle();
      expect(find.text('Justificatifs'), findsOneWidget);
    });

    testWidgets('une dépense annulée reste consultable', (tester) async {
      await openExpenses(tester, MoneyRoutes.expenses);
      expect(find.byTooltip('Annuler la dépense'), findsOneWidget);
      await tapText(tester, 'Annulée');
      expect(find.text('Doublon'), findsOneWidget);
    });

    testWidgets('annulation : motif trop court refusé, puis envoyé', (
      tester,
    ) async {
      final (app, _) = await openExpenses(tester, MoneyRoutes.expenses);
      await tester.tap(find.byTooltip('Annuler la dépense'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Motif de l’annulation'), findsWidgets);
      expect(
        find.textContaining('sera extournée au grand livre'),
        findsOneWidget,
      );
      final reason = find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(reason, 'x');
      await tester.tap(find.text('Oui, annuler'));
      await tester.pumpAndSettle();
      expect(
        find.text('Le motif doit contenir au moins 3 caractères.'),
        findsOneWidget,
      );
      expect(app.api.calls.where((c) => c.method == 'POST'), isEmpty);
      await tester.enterText(reason, 'Doublon de saisie');
      await tester.tap(find.text('Oui, annuler'));
      await tester.pumpAndSettle();
      final cancel = app.api.calls.singleWhere((c) => c.method == 'POST');
      expect(cancel.path, '$expensesPath/$expenseId/cancel');
      expect(cancel.body, {'reason': 'Doublon de saisie'});
      expect(cancel.headers!['Idempotency-Key'], isNotEmpty);
      expect(find.text('Dépense annulée'), findsOneWidget);
      expect(app.api.calls.last.method, 'GET');
    });

    testWidgets('« Non » ferme le dialogue sans rien envoyer', (tester) async {
      final (app, _) = await openExpenses(tester, MoneyRoutes.expenses);
      await tester.tap(find.byTooltip('Annuler la dépense'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Non'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(app.api.calls.where((c) => c.method == 'POST'), isEmpty);
    });

    testWidgets('annulation refusée par le serveur : message affiché', (
      tester,
    ) async {
      final server = ExpensesApi()
        ..script['POST /charges/expenses/$expenseId/cancel'] = [
          twoFactorRequired(),
        ];
      await openExpenses(tester, MoneyRoutes.expenses, server: server);
      await tester.tap(find.byTooltip('Annuler la dépense'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(TextField),
        ),
        'Doublon de saisie',
      );
      await tester.tap(find.text('Oui, annuler'));
      await tester.pumpAndSettle();
      expect(find.textContaining('double authentification'), findsOneWidget);
    });
  });
}
