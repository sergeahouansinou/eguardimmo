import 'package:dio/dio.dart';
import 'package:eguardimmo/features/agency/money/banking/banking_route_names.dart';
import 'package:eguardimmo/features/agency/money/money_route_names.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'banking_harness.dart';

void main() {
  group('rapprochement', () {
    for (final (label, typed, sent) in [
      ('nul', '0', '0'),
      ('négatif', '-12,50', '-1250'),
    ]) {
      testWidgets('construction : solde $label accepté et envoyé signé', (
        tester,
      ) async {
        final opened = await openBanking(
          tester,
          BankingRoutes.reconciliationBuild,
          size: const Size(375, 1800),
        );
        await tester.tap(find.text('Choisir une date'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).last, typed);
        await tester.tap(find.text('Construire l’état'));
        await tester.pumpAndSettle();
        expect(find.text('Le montant doit être positif'), findsNothing);
        expect(find.text('Montant invalide'), findsNothing);
        final post = bankingWritesOf(opened.app).single;
        final form = post.body! as FormData;
        expect(Map.fromEntries(form.fields)['bank_balance'], sent);
      });
    }

    testWidgets('liste des états et règles à 320 px', (tester) async {
      await openBanking(tester, MoneyRoutes.reconciliations);
      expect(tester.takeException(), isNull);
      expect(find.textContaining('Arrêté au'), findsWidgets);
    });
  });

  group('règles bancaires', () {
    testWidgets('règle : minimum supérieur au maximum refusé', (tester) async {
      final opened = await openBanking(tester, BankingRoutes.rules);
      await tester.tap(find.byTooltip('Nouvelle règle'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Frais');
      await tester.enterText(fields.at(3), '200');
      await tester.enterText(fields.at(4), '100');
      await tester.tap(find.text('Enregistrer la règle'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Le montant minimum dépasse le montant maximum.'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(bankingWritesOf(opened.app), isEmpty);
    });
  });

  group('paiement en ligne', () {
    testWidgets('la touche « rechercher » du clavier lance la recherche', (
      tester,
    ) async {
      final opened = await openBanking(tester, MoneyRoutes.onlinePayments);
      await tester.enterText(find.byType(TextField).first, 'Dupont');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      final last = opened.app.api.calls.lastWhere(
        (c) => c.path.contains('online-payments'),
      );
      expect('${last.path} ${last.query}', contains('Dupont'));
    });
  });
}
