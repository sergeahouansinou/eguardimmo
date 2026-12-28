import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/utils/formatters.dart';
import 'package:eguardimmo/features/agency/money/money_route_names.dart';
import 'package:eguardimmo/features/agency/money/rent/models/payment_commands.dart';
import 'package:eguardimmo/features/agency/money/rent/rent_route_names.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fakes.dart';
import '../select_helper.dart';
import 'rent_fixtures.dart';
import 'rent_harness.dart';

List<RecordedCall> posts(FakeApiClient api) =>
    api.calls.where((c) => c.method == 'POST').toList();

const tall = Size(320, 2400);

String _rest(int minor) => Formatters.money(minor, currency: 'EUR');

void main() {
  group('139 · Quittances', () {
    testWidgets('le titre suit l’entrée du menu', (tester) async {
      await openRent(tester, MoneyRoutes.installments);
      expect(find.text('Appels de loyer'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await openRent(tester, MoneyRoutes.receipts);
      expect(find.text('Quittances'), findsOneWidget);
      expect(find.text('Appels de loyer'), findsNothing);
    });

    testWidgets('liste : locataire, statut, totaux et ouverture de la fiche', (
      tester,
    ) async {
      await openRent(tester, MoneyRoutes.installments, size: tall);
      expect(tester.takeException(), isNull);
      expect(find.text('Camille Hernandez'), findsWidgets);
      expect(find.text('En retard'), findsWidgets);
      await tester.tap(find.byTooltip('Voir le détail'));
      await tester.pumpAndSettle();
      expect(find.text('Paiements liés'), findsOneWidget);
    });

    testWidgets('texte agrandi à 200 % sans débordement', (tester) async {
      await openRent(tester, MoneyRoutes.installments, textScale: 2);
      expect(tester.takeException(), isNull);
    });

    testWidgets('recherche sans résultat : état vide', (tester) async {
      await openRent(tester, MoneyRoutes.installments);
      await tester.enterText(find.byType(TextField).first, 'introuvable');
      await tester.pumpAndSettle();
      expect(find.text('Aucune quittance trouvée'), findsOneWidget);
      expect(
        find.text('Modifiez votre recherche ou vos filtres.'),
        findsOneWidget,
      );
    });

    testWidgets('onglet Récurrentes : appel de loyer par bail', (tester) async {
      await openRent(tester, MoneyRoutes.installments);
      await tester.tap(find.text('Récurrentes'));
      await tester.pumpAndSettle();
      expect(find.text('BL-2026-71891'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('panne réseau : échec affiché avec Réessayer', (tester) async {
      await openRent(
        tester,
        MoneyRoutes.installments,
        server: RentApi()..offline = true,
      );
      expect(find.text('Réessayer'), findsOneWidget);
      expect(find.text('Aucune quittance trouvée'), findsNothing);
    });
  });

  group('139 · Nouvelle échéance', () {
    testWidgets('« + » ouvre l’appel de loyer', (tester) async {
      await openRent(tester, MoneyRoutes.installments);
      await tester.tap(find.byTooltip('Nouvelle échéance'));
      await tester.pumpAndSettle();
      expect(find.text('Appel de loyer'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('sans droit d’opération : pas de « + »', (tester) async {
      await openRent(
        tester,
        MoneyRoutes.installments,
        server: RentApi()..rolesBody = rolesJson(operations: 'read'),
      );
      expect(find.byTooltip('Nouvelle échéance'), findsNothing);
    });
  });

  group('140 · Quittance', () {
    testWidgets(
      'échéance partiellement payée : infos, paiements liés, actions',
      (tester) async {
        await openRent(
          tester,
          RentRoutes.installment,
          arguments: const ResourceArgs(installmentId),
          size: tall,
        );
        expect(tester.takeException(), isNull);
        expect(find.text('Informations'), findsOneWidget);
        expect(find.text('Paiements liés'), findsOneWidget);
        expect(find.text('Enregistrer un paiement'), findsWidgets);
        expect(find.text('Annulez d’abord les paiements liés'), findsNothing);
      },
    );

    testWidgets('annulation avec paiements liés : refusée avec explication', (
      tester,
    ) async {
      await openRent(
        tester,
        RentRoutes.installment,
        arguments: const ResourceArgs(installmentId),
      );
      await tester.tap(find.text('Annuler l’échéance'));
      await tester.pumpAndSettle();
      expect(find.text('Annulez d’abord les paiements liés'), findsOneWidget);
    });

    testWidgets('échéance payée : quittance téléchargeable', (tester) async {
      final server = RentApi()
        ..installmentBody = installmentJson(
          status: 'paid',
          overdue: false,
          outstanding: 0,
          receiptState: 'issued',
          receipt: {
            'id': receiptId,
            'number': 'QT-2026-0001',
            'issued_on': '2026-12-21',
            'fingerprint': 'abc',
            'is_void': false,
          },
        );
      await openRent(
        tester,
        RentRoutes.installment,
        arguments: const ResourceArgs(installmentId),
        server: server,
      );
      expect(find.text('Télécharger le PDF'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('texte agrandi à 200 % sans débordement', (tester) async {
      await openRent(
        tester,
        RentRoutes.installment,
        arguments: const ResourceArgs(installmentId),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('141 · Appel de loyer', () {
    testWidgets('génération : bail choisi, échéancier lu, appel envoyé', (
      tester,
    ) async {
      final server = RentApi(
        onWrite: (call) => {
          'data': {'created': 1, 'existing': 0},
        },
      );
      final opened = await openRent(
        tester,
        RentRoutes.newInstallment,
        server: server,
      );
      expect(find.text('Générer l’appel de loyer'), findsWidgets);
      await choose(tester, 'Bail *', 'Camille Hernandez');
      expect(find.text('Échéancier du bail'), findsOneWidget);
      await tester.tap(find.text('Générer l’appel de loyer'));
      await tester.pumpAndSettle();
      expect(
        posts(opened.api).single.path,
        '$rentBase/leases/$leaseId/installments/generate',
      );
      expect(find.text('Générer l’appel de loyer'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('sans bail choisi : message de validation, aucun envoi', (
      tester,
    ) async {
      final opened = await openRent(tester, RentRoutes.newInstallment);
      await tester.tap(find.text('Générer l’appel de loyer'));
      await tester.pumpAndSettle();
      expect(find.text('Choisissez le bail à facturer.'), findsOneWidget);
      expect(posts(opened.api), isEmpty);
    });
  });

  group('142 · Paiements', () {
    testWidgets('encaissements : référence, moyen, imputation, total', (
      tester,
    ) async {
      await openRent(tester, MoneyRoutes.payments);
      expect(tester.takeException(), isNull);
      expect(find.text('VIR-TEST-1'), findsWidgets);
      expect(find.text('Imputé sur'), findsWidgets);
    });

    testWidgets('onglet En ligne : paiement par carte', (tester) async {
      await openRent(tester, MoneyRoutes.payments);
      await tester.tap(find.text('En ligne'));
      await tester.pumpAndSettle();
      expect(find.text('Encaissé en ligne'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('liste vide : état vide', (tester) async {
      await openRent(
        tester,
        MoneyRoutes.payments,
        server: RentApi()..payments = [],
      );
      expect(find.text('Aucun paiement trouvé'), findsOneWidget);
    });

    testWidgets('texte agrandi à 200 % sans débordement', (tester) async {
      await openRent(tester, MoneyRoutes.payments, textScale: 2);
      expect(tester.takeException(), isNull);
    });
  });

  group('143 · Nouveau paiement', () {
    testWidgets('bail choisi dans un sélecteur avec recherche', (tester) async {
      await openRent(tester, RentRoutes.newPayment, size: tall);
      await openSelector(tester, 'Bail *');
      await tester.enterText(
        find.widgetWithText(TextField, 'Rechercher'),
        'introuvable',
      );
      await tester.pumpAndSettle();
      expect(find.text('Aucun résultat.'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Rechercher'),
        'camille',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Camille Hernandez').last);
      await tester.pumpAndSettle();
      expect(find.text('Solder · ${_rest(35000)}'), findsOneWidget);
    });

    testWidgets('validation : champs requis signalés, aucun envoi', (
      tester,
    ) async {
      final opened = await openRent(tester, RentRoutes.newPayment);
      expect(find.text('Nouveau paiement'), findsWidgets);
      await tester.tap(find.text('Enregistrer le paiement'));
      await tester.pumpAndSettle();
      expect(posts(opened.api), isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('chemin nominal : solde exact puis envoi du montant', (
      tester,
    ) async {
      final server = RentApi(
        onWrite: (call) => {
          'data': paymentJson(receipts: {installmentId: 'issued'}),
        },
      );
      final opened = await openRent(
        tester,
        RentRoutes.newPayment,
        arguments: const PaymentTarget(leaseId: leaseId),
        server: server,
      );
      await tester.tap(find.text('Solde exact'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enregistrer le paiement'));
      await tester.pumpAndSettle();
      final post = posts(opened.api).single;
      expect(post.body, containsPair('amount', 35000));
      expect(post.body, containsPair('method', 'transfer'));
      expect(post.headers!['Idempotency-Key'], isNotEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('refus 422 : message du serveur sous le champ', (tester) async {
      final server = RentApi(
        onWrite: (call) => problem(
          422,
          'validation_failed',
          'Les données sont invalides.',
          fieldErrors: {
            'amount': ['Le montant doit être supérieur à zéro.'],
          },
        ),
      );
      await openRent(
        tester,
        RentRoutes.newPayment,
        arguments: const PaymentTarget(leaseId: leaseId),
        server: server,
      );
      await tester.tap(find.text('Solde exact'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enregistrer le paiement'));
      await tester.pumpAndSettle();
      expect(find.text('Le montant doit être supérieur à zéro.'), findsWidgets);
    });
  });

  group('144 · Paiements d’une quittance', () {
    testWidgets('résumé, historique et bouton d’enregistrement', (
      tester,
    ) async {
      await openRent(
        tester,
        RentRoutes.installmentPayments,
        arguments: const ResourceArgs(installmentId),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Historique · 1'), findsOneWidget);
      expect(find.text('Total payé'), findsOneWidget);
      expect(find.text('Reste à payer'), findsOneWidget);
      expect(find.text('Enregistrer un paiement'), findsOneWidget);
      expect(find.text('VIR-TEST-1'), findsOneWidget);
    });

    testWidgets('annulation d’un paiement : motif exigé puis envoi', (
      tester,
    ) async {
      final server = RentApi(
        onWrite: (call) => {'data': paymentJson(status: 'cancelled')},
      );
      final opened = await openRent(
        tester,
        RentRoutes.installmentPayments,
        arguments: const ResourceArgs(installmentId),
        server: server,
        size: tall,
      );
      await tester.tap(find.byTooltip('Annuler le paiement'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirmer'));
      await tester.pumpAndSettle();
      expect(
        find.text('Indiquez un motif de 2 caractères minimum.'),
        findsOneWidget,
      );
      expect(posts(opened.api), isEmpty);
      await tester.enterText(find.byType(TextField).last, 'Erreur de saisie');
      await tester.tap(find.text('Confirmer'));
      await tester.pumpAndSettle();
      final post = posts(opened.api).single;
      expect(post.path, '$rentBase/payments/$paymentId/cancel');
      expect(post.body, {'reason': 'Erreur de saisie'});
    });

    testWidgets('aucun paiement : état vide', (tester) async {
      await openRent(
        tester,
        RentRoutes.installmentPayments,
        arguments: const ResourceArgs(installmentId),
        server: RentApi()..payments = [],
      );
      expect(find.text('Aucun paiement trouvé'), findsOneWidget);
      expect(find.text('Modifiez ou initialisez le filtre.'), findsOneWidget);
    });

    testWidgets('texte agrandi à 200 % sans débordement', (tester) async {
      await openRent(
        tester,
        RentRoutes.installmentPayments,
        arguments: const ResourceArgs(installmentId),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
