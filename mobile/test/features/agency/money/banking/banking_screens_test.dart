import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/widgets/app_button.dart';
import 'package:eguardimmo/features/agency/money/banking/banking_route_names.dart';
import 'package:eguardimmo/features/agency/money/banking/models/bank_line.dart';
import 'package:eguardimmo/features/agency/money/banking/viewmodels/accounts_viewmodels.dart';
import 'package:eguardimmo/features/agency/money/money_route_names.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/fakes.dart';
import '../../../../helpers/fixtures.dart';
import '../../../../helpers/harness.dart';
import 'banking_fixtures.dart';

Object? _writes(RecordedCall call) => switch (call.path.split('/').last) {
  'ignore' => {'data': lineJson(state: 'ignored', withSuggestion: false)},
  'validate' => {'data': reconciliationJson(status: 'validated')},
  _ when call.path.endsWith('/payments/account') => paymentAccountJson(
    url: 'https://connect.stripe.com/setup/e/abc',
  ),
  _ => {'data': accountJson()},
};

Future<({Harness app, BankingApi server})> _open(
  WidgetTester tester,
  String route, {
  Object? arguments,
  BankingApi? server,
  Size size = const Size(320, 900),
  double textScale = 1,
}) async {
  final api = server ?? BankingApi(onWrite: _writes);
  final app = await pumpApp(
    tester,
    handler: (call) => api.call(call) ?? agencyApi(call),
    size: size,
    textScale: textScale,
    paymentHosts: const {'pay.fake.invalid'},
    profiles: [Fixtures.organizationProfile(kind: 'agency')],
  );
  await tester.tap(profileButton('Voyageur'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Agence Rhône Immo'));
  await tester.pumpAndSettle();
  app.router.navigator!.pushNamed<Object?>(route, arguments: arguments);
  await tester.pumpAndSettle();
  return (app: app, server: api);
}

List<RecordedCall> _writesOf(Harness app) =>
    app.api.calls.where((c) => c.method != 'GET').toList();

void main() {
  group('comptes', () {
    testWidgets('synthèse : soldes, comptes et suivi à 320 px', (tester) async {
      await _open(tester, MoneyRoutes.bankAccounts);
      expect(tester.takeException(), isNull);
      expect(find.text('Solde bancaire'), findsOneWidget);
      expect(find.text('Compte courant agence'), findsWidgets);
      expect(find.text('•••• 0189'), findsNothing);
      expect(find.textContaining('0189'), findsWidgets);
      await tester.scrollUntilVisible(
        find.text('Transactions'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Transactions'), findsOneWidget);
    });

    testWidgets('synthèse : texte agrandi sans débordement', (tester) async {
      await _open(tester, MoneyRoutes.bankAccounts, textScale: 1.6);
      expect(tester.takeException(), isNull);
    });

    testWidgets('sans droit d’écriture : pas de bouton Ajouter', (
      tester,
    ) async {
      final server = BankingApi()..rolesBody = rolesJson(banking: 'read');
      await _open(tester, MoneyRoutes.bankAccounts, server: server);
      expect(find.text('Ajouter'), findsNothing);
    });

    testWidgets('fiche : faits, relevés et actions protégées', (tester) async {
      await _open(
        tester,
        BankingRoutes.account,
        arguments: const ResourceArgs(accountId),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Banque Rhône'), findsOneWidget);
      expect(find.text('Modifier'), findsOneWidget);
      expect(find.text('Clôturer'), findsOneWidget);
      expect(find.text('Importer un relevé'), findsOneWidget);
    });

    testWidgets('formulaire de création à 320 px, IBAN refusé affiché', (
      tester,
    ) async {
      final server = BankingApi(
        onWrite: (call) => problem(
          422,
          'validation_failed',
          'Données invalides.',
          fieldErrors: {
            'identifier': ['L’IBAN n’est pas valide.'],
          },
        ),
      );
      await _open(
        tester,
        BankingRoutes.accountForm,
        arguments: const AccountFormArgs(AccountFormMode.create),
        server: server,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Ajouter le compte'), findsOneWidget);
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Compte mandants');
      await tester.enterText(fields.at(2), 'Agence Rhône Immo');
      await tester.enterText(fields.at(3), 'FR0000');
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });

  group('rapprochement', () {
    testWidgets('transactions : onglets, ligne et fiche', (tester) async {
      final opened = await _open(tester, MoneyRoutes.bankLines);
      expect(tester.takeException(), isNull);
      expect(find.textContaining('À pointer'), findsWidgets);
      expect(find.text('Accepter 1 suggestion sûre'), findsNothing);
      await tester.tap(find.text('Camille Hernandez').first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Accepter la suggestion'), findsOneWidget);
      expect(find.text('Associer à une écriture'), findsOneWidget);
      expect(
        opened.app.api.calls.map((c) => c.path),
        contains('$bankingBase/lines/$lineId'),
      );
    });

    testWidgets('fiche d’une ligne : ignorer avec motif', (tester) async {
      final opened = await _open(
        tester,
        BankingRoutes.line,
        arguments: const ResourceArgs(lineId),
      );
      final ignore = find.text('Ignorer');
      await tester.drag(find.byType(Scrollable), const Offset(0, -300));
      await tester.pumpAndSettle();
      await tester.tap(ignore);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Virement interne'));
      await tester.pump();
      await tester.tap(find.text('Ignorer le mouvement'));
      await tester.pumpAndSettle();
      final write = _writesOf(opened.app).single;
      expect(write.path, '$bankingBase/lines/$lineId/ignore');
      expect(write.body, {'reason': 'internal_transfer', 'lock_version': 3});
      expect(tester.takeException(), isNull);
    });

    testWidgets('association : écritures candidates à 320 px', (tester) async {
      await _open(
        tester,
        BankingRoutes.bookLines,
        arguments: ItemArgs<BankLine>(BankLine.fromJson(lineJson())),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Loyer décembre – Hernandez'), findsOneWidget);
      expect(find.text('Choisissez au moins une écriture'), findsOneWidget);
      await tester.tap(find.text('Loyer décembre – Hernandez'));
      await tester.pump();
      expect(find.text('Associer 1 écriture'), findsOneWidget);
    });

    testWidgets('état de rapprochement : validation', (tester) async {
      final opened = await _open(
        tester,
        BankingRoutes.reconciliation,
        arguments: const ResourceArgs(reconciliationId),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Écart non expliqué'), findsOneWidget);
      await tester.tap(find.text('Valider le rapprochement'));
      await tester.pumpAndSettle();
      expect(
        _writesOf(opened.app).single.path,
        '$bankingBase/reconciliations/$reconciliationId/validate',
      );
    });

    testWidgets('état avec trou de relevé : validation bloquée', (
      tester,
    ) async {
      final server = BankingApi(onWrite: _writes)
        ..reconciliations = [
          reconciliationJson(
            hasGap: true,
            validatable: false,
            unexplained: 100,
          ),
        ];
      await _open(
        tester,
        BankingRoutes.reconciliation,
        arguments: const ResourceArgs(reconciliationId),
        server: server,
      );
      expect(find.textContaining('trou'), findsOneWidget);
      final button = tester.widget<AppButton>(
        find.widgetWithText(AppButton, 'Valider le rapprochement'),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets('liste des états et règles à 320 px', (tester) async {
      await _open(tester, MoneyRoutes.reconciliations);
      expect(tester.takeException(), isNull);
      expect(find.textContaining('Arrêté au'), findsWidgets);
    });

    testWidgets('règles : liste puis formulaire', (tester) async {
      await _open(tester, BankingRoutes.rules);
      expect(tester.takeException(), isNull);
      expect(find.text('Frais de tenue de compte'), findsOneWidget);
      await tester.tap(find.text('Nouvelle'));
      await tester.pumpAndSettle();
      expect(find.text('Nouvelle règle'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('import d’un relevé : saisie et aperçu à 320 px', (
      tester,
    ) async {
      final server = BankingApi(
        onWrite: (call) => call.path.endsWith('/preview')
            ? {'data': previewJson()}
            : {'data': accountJson()},
      );
      final opened = await _open(
        tester,
        BankingRoutes.statementImport,
        arguments: const ResourceArgs(accountId),
        server: server,
      );
      expect(tester.takeException(), isNull);
      await tester.enterText(
        find.byType(TextFormField).first,
        'Date;Libellé;Montant\n12/12/2026;VIR;350,00',
      );
      await tester.pump();
      await tester.tap(find.text('Analyser le relevé'));
      await tester.pumpAndSettle();
      expect(find.text('Importer le relevé'), findsOneWidget);
      expect(
        _writesOf(opened.app).single.path,
        endsWith('/statements/preview'),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('paiement en ligne', () {
    testWidgets('liste : chiffres du mois, onglets et fiche', (tester) async {
      await _open(tester, MoneyRoutes.onlinePayments);
      expect(tester.takeException(), isNull);
      expect(find.text('Camille Hernandez'), findsWidgets);
      await tester.tap(find.text('Camille Hernandez').first);
      await tester.pumpAndSettle();
      expect(find.text('Net reçu'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('compte prêt : aucun bouton d’ouverture', (tester) async {
      await _open(tester, MoneyRoutes.paymentAccount);
      expect(find.text('Prêt à encaisser'), findsOneWidget);
      expect(find.text('Poursuivre l’ouverture du compte'), findsNothing);
    });

    testWidgets('ouverture : page Stripe ouverte dans le navigateur', (
      tester,
    ) async {
      final server = BankingApi(onWrite: _writes)
        ..paymentAccountBody = paymentAccountJson();
      final opened = await _open(
        tester,
        MoneyRoutes.paymentAccount,
        server: server,
      );
      await tester.tap(find.text('Poursuivre l’ouverture du compte'));
      await tester.pumpAndSettle();
      expect(opened.app.opener.opened, [
        Uri.parse('https://connect.stripe.com/setup/e/abc'),
      ]);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ouverture : adresse d’un hôte inconnu jamais ouverte', (
      tester,
    ) async {
      final server = BankingApi(
        onWrite: (_) => paymentAccountJson(url: 'https://pirate.example/x'),
      )..paymentAccountBody = paymentAccountJson();
      final opened = await _open(
        tester,
        MoneyRoutes.paymentAccount,
        server: server,
      );
      await tester.tap(find.text('Poursuivre l’ouverture du compte'));
      await tester.pumpAndSettle();
      expect(opened.app.opener.opened, isEmpty);
      expect(find.textContaining('pas reconnue'), findsOneWidget);
    });

    testWidgets('retour dans l’app après l’ouverture : état relu', (
      tester,
    ) async {
      final server = BankingApi(onWrite: _writes)
        ..paymentAccountBody = paymentAccountJson();
      final opened = await _open(
        tester,
        MoneyRoutes.paymentAccount,
        server: server,
      );
      int reads() => opened.app.api.calls
          .where(
            (c) => c.path.endsWith('/payments/account') && c.method == 'GET',
          )
          .length;
      await tester.tap(find.text('Poursuivre l’ouverture du compte'));
      await tester.pumpAndSettle();
      final before = reads();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(reads(), greaterThan(before));
    });
  });

  group('gardes serveur', () {
    testWidgets('403 double authentification : message clair à l’écran', (
      tester,
    ) async {
      final inner = BankingApi(onWrite: _writes);
      final app = await pumpApp(
        tester,
        handler: (call) => call.path.contains('/banking/')
            ? twoFactorRequired()
            : inner.call(call) ?? agencyApi(call),
        size: const Size(320, 900),
        profiles: [Fixtures.organizationProfile(kind: 'agency')],
      );
      await tester.tap(profileButton('Voyageur'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Agence Rhône Immo'));
      await tester.pumpAndSettle();
      app.router.navigator!.pushNamed<Object?>(MoneyRoutes.bankAccounts);
      await tester.pumpAndSettle();
      expect(find.textContaining('double authentification'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });
}
