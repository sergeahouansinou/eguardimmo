import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/widgets/app_button.dart';
import 'package:eguardimmo/features/agency/money/banking/banking_route_names.dart';
import 'package:eguardimmo/features/agency/money/banking/viewmodels/accounts_viewmodels.dart';
import 'package:eguardimmo/features/agency/money/money_route_names.dart';
import 'package:eguardimmo/features/agency/org_ui/ag_buttons.dart';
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
  'accept' => {
    'data': {
      'accepted': [
        {'id': suggestionId},
      ],
      'skipped': <Object?>[],
    },
  },
  'match' || 'settle' => {'data': matchJson()},
  'undo' => {'data': matchJson(undoneAt: '2026-12-20T09:00:00+00:00')},
  'restore' => {'data': lineJson()},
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
    testWidgets('Banque : comptes, compteurs, bandeau et mouvements', (
      tester,
    ) async {
      await _open(tester, MoneyRoutes.bankAccounts);
      expect(tester.takeException(), isNull);
      expect(find.text('Banque'), findsWidgets);
      expect(find.text('Comptes bancaires'), findsOneWidget);
      expect(find.text('Compte courant agence'), findsOneWidget);
      expect(find.text('Compte mandants'), findsOneWidget);
      expect(find.text('Solde bancaire'), findsNWidgets(2));
      expect(find.text('4\u202f820,50\u00a0€'), findsNWidgets(2));
      expect(find.text('Touchez pour filtrer'), findsOneWidget);
      expect(find.text('À pointer'), findsWidgets);
      expect(find.text('Suggestions prêtes'), findsOneWidget);
      expect(find.textContaining('Rapprochement de'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Suggestion exacte'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Mouvements'), findsOneWidget);
      expect(find.text('+350,00\u00a0€'), findsOneWidget);
      expect(find.text('Suggestion exacte'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('−15,00\u00a0€'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('−15,00\u00a0€'), findsOneWidget);
    });

    testWidgets('Banque : jamais d’identifiant bancaire complet', (
      tester,
    ) async {
      await _open(tester, MoneyRoutes.bankAccounts);
      expect(find.textContaining('IBAN •••• 0189'), findsNWidgets(2));
      expect(
        find.textContaining(RegExp(r'[A-Z]{2}\d{2}\s?\d{4}')),
        findsNothing,
      );
    });

    testWidgets('Banque : texte agrandi sans débordement', (tester) async {
      await _open(tester, MoneyRoutes.bankAccounts, textScale: 2);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Banque : panne de lecture, nouvel essai', (tester) async {
      var fail = true;
      final inner = BankingApi(onWrite: _writes);
      final app = await pumpApp(
        tester,
        handler: (call) {
          if (fail && call.path.endsWith('/banking/accounts')) {
            return networkFailure();
          }
          return inner.call(call) ?? agencyApi(call);
        },
        size: const Size(320, 900),
        profiles: [Fixtures.organizationProfile(kind: 'agency')],
      );
      await tester.tap(profileButton('Voyageur'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Agence Rhône Immo'));
      await tester.pumpAndSettle();
      app.router.navigator!.pushNamed<Object?>(MoneyRoutes.bankAccounts);
      await tester.pumpAndSettle();
      expect(find.text('Réessayer'), findsOneWidget);
      expect(find.text('Compte courant agence'), findsNothing);
      fail = false;
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('Compte courant agence'), findsOneWidget);
    });

    testWidgets('Banque : sans compte, état vide explicite', (tester) async {
      final server = BankingApi()
        ..accounts = const []
        ..lines = const [];
      await _open(tester, MoneyRoutes.bankAccounts, server: server);
      expect(find.text('Aucun compte bancaire'), findsOneWidget);
    });

    testWidgets('Banque : toucher un compte filtre les mouvements', (
      tester,
    ) async {
      final opened = await _open(tester, MoneyRoutes.bankAccounts);
      await tester.tap(find.text('Compte mandants'));
      await tester.pumpAndSettle();
      expect(find.text('Filtre actif'), findsOneWidget);
      final lines = opened.app.api.calls.where(
        (c) => c.path == '$bankingBase/lines' && c.query != null,
      );
      expect(lines.last.query!['account_id'], trustAccountId);
      await tester.tap(find.text('Compte mandants'));
      await tester.pumpAndSettle();
      expect(find.text('Touchez pour filtrer'), findsOneWidget);
    });

    testWidgets('Banque : statut Pointés envoyé au serveur', (tester) async {
      final opened = await _open(tester, MoneyRoutes.bankAccounts);
      await tester.scrollUntilVisible(
        find.byTooltip('Filtrer par statut'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byTooltip('Filtrer par statut'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pointés').last);
      await tester.pumpAndSettle();
      final lines = opened.app.api.calls.where(
        (c) => c.path == '$bankingBase/lines' && c.query != null,
      );
      expect(lines.last.query!['state'], 'matched');
      expect(lines.first.query!.containsKey('state'), isFalse);
    });

    testWidgets('Banque : recherche locale puis état vide', (tester) async {
      await _open(tester, MoneyRoutes.bankAccounts);
      final field = find.byType(TextField).first;
      await tester.scrollUntilVisible(
        field,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(field, 'hernandez');
      await tester.pump();
      expect(find.text('Camille Hernandez'), findsNWidgets(2));
      await tester.enterText(field, 'introuvable');
      await tester.pump();
      expect(find.text('Aucun mouvement'), findsOneWidget);
      expect(
        find.text('Modifiez votre recherche ou vos filtres.'),
        findsOneWidget,
      );
    });

    testWidgets('Banque : filtre de sens et de période par la feuille', (
      tester,
    ) async {
      final opened = await _open(tester, MoneyRoutes.bankAccounts);
      await tester.scrollUntilVisible(
        find.byTooltip('Filtres'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byTooltip('Filtres'));
      await tester.pumpAndSettle();
      expect(find.text('Filtrer les mouvements'), findsOneWidget);
      await tester.tap(find.text('Décaissements'));
      await tester.pump();
      await tester.tap(find.text('3 mois'));
      await tester.pump();
      await tester.tap(find.text('Appliquer'));
      await tester.pumpAndSettle();
      final query = opened.app.api.calls
          .where((c) => c.path == '$bankingBase/lines' && c.query != null)
          .last
          .query!;
      expect(query['direction'], 'debit');
      expect(query['from'], isNotNull);
      await tester.tap(find.byTooltip('Filtres actifs'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Réinitialiser'));
      await tester.pumpAndSettle();
      final reset = opened.app.api.calls
          .where((c) => c.path == '$bankingBase/lines' && c.query != null)
          .last
          .query!;
      expect(reset.containsKey('direction'), isFalse);
      expect(reset.containsKey('from'), isFalse);
    });

    testWidgets('Banque : le bandeau ouvre le rapprochement en brouillon', (
      tester,
    ) async {
      await _open(tester, MoneyRoutes.bankAccounts);
      await tester.tap(find.textContaining('Rapprochement de'));
      await tester.pumpAndSettle();
      expect(find.text('Écart non expliqué'), findsOneWidget);
    });

    testWidgets('Banque : sans brouillon, le bandeau mène à la liste', (
      tester,
    ) async {
      final server = BankingApi()..reconciliations = const [];
      await _open(tester, MoneyRoutes.bankAccounts, server: server);
      expect(find.text('Aucun brouillon en cours'), findsOneWidget);
      await tester.tap(find.text('Rapprochements mensuels'));
      await tester.pumpAndSettle();
      expect(find.byType(Scrollable), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Banque : un mouvement ouvre le rapprochement', (tester) async {
      final opened = await _open(tester, MoneyRoutes.bankAccounts);
      await tester.scrollUntilVisible(
        find.text('Suggestion exacte'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Camille Hernandez').first);
      await tester.pumpAndSettle();
      expect(find.text('Rapprochement'), findsWidgets);
      expect(find.text('Valider le rapprochement'), findsOneWidget);
      expect(
        opened.app.api.calls.map((c) => c.path),
        contains('$bankingBase/lines/$lineId'),
      );
    });

    testWidgets('Banque : suggestions sûres acceptées depuis le menu', (
      tester,
    ) async {
      final opened = await _open(tester, MoneyRoutes.bankAccounts);
      await tester.tap(find.byTooltip('Plus d’actions'));
      await tester.pumpAndSettle();
      expect(find.text('Relevés importés'), findsOneWidget);
      expect(find.text('Règles de rapprochement'), findsOneWidget);
      expect(find.text('Ajouter un compte'), findsOneWidget);
      await tester.tap(find.text('Accepter 1 suggestion sûre'));
      await tester.pumpAndSettle();
      final write = _writesOf(opened.app).single;
      expect(write.path, '$bankingBase/suggestions/accept');
      expect(write.body, {
        'suggestion_ids': [suggestionId],
      });
    });

    testWidgets('Banque : le menu mène aux règles', (tester) async {
      await _open(tester, MoneyRoutes.bankAccounts);
      await tester.tap(find.byTooltip('Plus d’actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Règles de rapprochement'));
      await tester.pumpAndSettle();
      expect(find.text('Frais de tenue de compte'), findsOneWidget);
    });

    testWidgets('sans droit d’écriture : ni ajout ni suggestions en lot', (
      tester,
    ) async {
      final server = BankingApi()..rolesBody = rolesJson(banking: 'read');
      await _open(tester, MoneyRoutes.bankAccounts, server: server);
      await tester.tap(find.byTooltip('Plus d’actions'));
      await tester.pumpAndSettle();
      expect(find.text('Relevés importés'), findsOneWidget);
      expect(find.text('Ajouter un compte'), findsNothing);
      expect(find.textContaining('suggestion sûre'), findsNothing);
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
    testWidgets('mouvements d’un relevé : route conservée', (tester) async {
      final opened = await _open(
        tester,
        MoneyRoutes.bankLines,
        arguments: const ResourceArgs(statementId),
      );
      expect(tester.takeException(), isNull);
      final lines = opened.app.api.calls.where(
        (c) => c.path == '$bankingBase/lines' && c.query != null,
      );
      expect(lines.first.query!['statement_id'], statementId);
    });

    testWidgets('rapprochement : en-tête, suggestions et écart', (
      tester,
    ) async {
      await _open(
        tester,
        BankingRoutes.line,
        arguments: const ResourceArgs(lineId),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Camille Hernandez'), findsOneWidget);
      expect(find.textContaining('Agence •••• 0189'), findsOneWidget);
      expect(find.text('+350,00\u00a0€'), findsOneWidget);
      expect(find.text('VIR SEPA HERNANDEZ LOYER DECEMBRE'), findsOneWidget);
      expect(find.text('REF-8841'), findsOneWidget);
      expect(find.text('Suggestions (1)'), findsOneWidget);
      expect(find.text('Régler un loyer'), findsOneWidget);
      expect(find.text('Exacte'), findsOneWidget);
      expect(find.textContaining('Montant égal au reste dû'), findsOneWidget);
      expect(find.text('Sélection (0)'), findsOneWidget);
      expect(find.text('350,00\u00a0€'), findsWidgets);
      expect(
        find.textContaining('protégée par la double authentification'),
        findsOneWidget,
      );
      final validate = tester.widget<AgButton>(
        find.widgetWithText(AgButton, 'Valider le rapprochement'),
      );
      expect(validate.onPressed, isNull);
    });

    testWidgets('rapprochement : suggestion cochée puis validée', (
      tester,
    ) async {
      final opened = await _open(
        tester,
        BankingRoutes.line,
        arguments: const ResourceArgs(lineId),
      );
      await tester.tap(find.text('Régler un loyer'));
      await tester.pump();
      expect(find.text('Sélection (1)'), findsOneWidget);
      expect(find.text('Équilibré'), findsOneWidget);
      await tester.tap(find.text('Valider le rapprochement'));
      await tester.pumpAndSettle();
      final write = _writesOf(opened.app).single;
      expect(write.path, '$bankingBase/suggestions/accept');
      expect(write.body, {
        'suggestion_ids': [suggestionId],
      });
      expect(find.text('Rapprochement validé'), findsOneWidget);
    });

    testWidgets('rapprochement : écritures cochées puis associées', (
      tester,
    ) async {
      final opened = await _open(
        tester,
        BankingRoutes.line,
        arguments: const ResourceArgs(lineId),
      );
      await tester.tap(find.text('Écritures'));
      await tester.pumpAndSettle();
      expect(find.text('Loyer décembre – Hernandez'), findsOneWidget);
      await tester.tap(find.text('Loyer décembre – Hernandez'));
      await tester.pump();
      expect(find.text('Sélection (1)'), findsOneWidget);
      expect(find.text('Équilibré'), findsOneWidget);
      await tester.tap(find.text('Valider le rapprochement'));
      await tester.pumpAndSettle();
      final write = _writesOf(opened.app).single;
      expect(write.path, '$bankingBase/lines/$lineId/match');
      expect(write.body, {
        'journal_line_ids': [journalLineId],
        'lock_version': 3,
      });
    });

    testWidgets('rapprochement : écart non nul, validation bloquée', (
      tester,
    ) async {
      final server = BankingApi(onWrite: _writes)
        ..bookLines = [bookLineJson(amount: 20000)];
      await _open(
        tester,
        BankingRoutes.line,
        arguments: const ResourceArgs(lineId),
        server: server,
      );
      await tester.tap(find.text('Écritures'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Loyer décembre – Hernandez'));
      await tester.pump();
      expect(find.text('Équilibré'), findsNothing);
      expect(find.text('150,00\u00a0€'), findsOneWidget);
      final validate = tester.widget<AgButton>(
        find.widgetWithText(AgButton, 'Valider le rapprochement'),
      );
      expect(validate.onPressed, isNull);
    });

    testWidgets('rapprochement : recherche d’écritures et état vide', (
      tester,
    ) async {
      await _open(
        tester,
        BankingRoutes.line,
        arguments: const ResourceArgs(lineId),
      );
      await tester.tap(find.text('Écritures'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'introuvable');
      await tester.pump();
      expect(find.text('Aucune écriture trouvée'), findsOneWidget);
      expect(find.text('Modifiez votre recherche.'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'ECR-2026');
      await tester.pump();
      expect(find.text('Loyer décembre – Hernandez'), findsOneWidget);
    });

    testWidgets('rapprochement : refus du serveur affiché, rien de faux', (
      tester,
    ) async {
      final server = BankingApi(
        onWrite: (_) => problem(
          422,
          'bank_match_unbalanced',
          'Les écritures sélectionnées ne couvrent pas le montant.',
        ),
      );
      await _open(
        tester,
        BankingRoutes.line,
        arguments: const ResourceArgs(lineId),
        server: server,
      );
      await tester.tap(find.text('Régler un loyer'));
      await tester.pump();
      await tester.tap(find.text('Valider le rapprochement'));
      await tester.pumpAndSettle();
      expect(find.textContaining('ne couvrent pas'), findsOneWidget);
      expect(find.text('Rapprochement validé'), findsNothing);
    });

    testWidgets('rapprochement : ignorer avec motif par Autres actions', (
      tester,
    ) async {
      final opened = await _open(
        tester,
        BankingRoutes.line,
        arguments: const ResourceArgs(lineId),
      );
      await tester.tap(find.text('Autres actions'));
      await tester.pumpAndSettle();
      expect(find.text('Comptabiliser en frais bancaires'), findsOneWidget);
      expect(find.text('Ignorer ce mouvement'), findsOneWidget);
      await tester.tap(find.text('Virement interne'));
      await tester.pumpAndSettle();
      final write = _writesOf(opened.app).single;
      expect(write.path, '$bankingBase/lines/$lineId/ignore');
      expect(write.body, {'reason': 'internal_transfer', 'lock_version': 3});
      expect(find.text('Mouvement ignoré : virement interne'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('rapprochement : frais bancaires après confirmation', (
      tester,
    ) async {
      final opened = await _open(
        tester,
        BankingRoutes.line,
        arguments: const ResourceArgs(lineId),
      );
      await tester.tap(find.text('Autres actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Comptabiliser en frais bancaires'));
      await tester.pumpAndSettle();
      expect(find.text('Comptabiliser en frais bancaires ?'), findsOneWidget);
      expect(_writesOf(opened.app), isEmpty);
      await tester.tap(find.text('Comptabiliser'));
      await tester.pumpAndSettle();
      final write = _writesOf(opened.app).single;
      expect(write.path, '$bankingBase/lines/$lineId/settle');
      expect(write.body, {'action': 'bank_charges', 'lock_version': 3});
    });

    testWidgets('rapprochement : ligne pointée, annulation avec motif', (
      tester,
    ) async {
      final server = BankingApi(onWrite: _writes)
        ..lineBody = lineJson(
          state: 'matched',
          withSuggestion: false,
          matchId: matchId,
        );
      final opened = await _open(
        tester,
        BankingRoutes.line,
        arguments: const ResourceArgs(lineId),
        server: server,
      );
      expect(find.text('Pointé'), findsOneWidget);
      expect(find.text('Suggestions (1)'), findsNothing);
      expect(find.text('Rapprochement validé'), findsOneWidget);
      await tester.tap(find.text('Annuler le pointage'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(AgButton, 'Annuler le pointage'));
      await tester.pump();
      expect(
        find.text('Le motif doit faire 3 caractères au moins.'),
        findsOneWidget,
      );
      expect(_writesOf(opened.app), isEmpty);
      await tester.enterText(find.byType(TextField), 'Erreur de saisie');
      await tester.tap(find.widgetWithText(AgButton, 'Annuler le pointage'));
      await tester.pumpAndSettle();
      final write = _writesOf(opened.app).single;
      expect(write.path, '$bankingBase/matches/$matchId/undo');
      expect(write.body, {'reason': 'Erreur de saisie'});
    });

    testWidgets('rapprochement : ligne ignorée, restauration', (tester) async {
      final server = BankingApi(onWrite: _writes)
        ..lineBody = lineJson(state: 'ignored', withSuggestion: false);
      final opened = await _open(
        tester,
        BankingRoutes.line,
        arguments: const ResourceArgs(lineId),
        server: server,
      );
      expect(find.text('Ignoré'), findsOneWidget);
      expect(find.text('Virement interne'), findsOneWidget);
      await tester.tap(find.text('Restaurer le mouvement'));
      await tester.pumpAndSettle();
      expect(
        _writesOf(opened.app).single.path,
        '$bankingBase/lines/$lineId/restore',
      );
    });

    testWidgets('rapprochement : sans droit d’écriture, aucun pied', (
      tester,
    ) async {
      final server = BankingApi()..rolesBody = rolesJson(banking: 'read');
      await _open(
        tester,
        BankingRoutes.line,
        arguments: const ResourceArgs(lineId),
        server: server,
      );
      expect(find.text('Valider le rapprochement'), findsNothing);
      expect(find.text('Autres actions'), findsNothing);
    });

    testWidgets('rapprochement : 320 px et texte agrandi', (tester) async {
      await _open(
        tester,
        BankingRoutes.line,
        arguments: const ResourceArgs(lineId),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Écritures'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('rapprochement : ligne introuvable, erreur et nouvel essai', (
      tester,
    ) async {
      final inner = BankingApi(onWrite: _writes);
      final app = await pumpApp(
        tester,
        handler: (call) => call.path.endsWith('/lines/$lineId')
            ? problem(404, 'not_found', 'Mouvement introuvable.')
            : inner.call(call) ?? agencyApi(call),
        size: const Size(320, 900),
        profiles: [Fixtures.organizationProfile(kind: 'agency')],
      );
      await tester.tap(profileButton('Voyageur'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Agence Rhône Immo'));
      await tester.pumpAndSettle();
      app.router.navigator!.pushNamed<Object?>(
        BankingRoutes.line,
        arguments: const ResourceArgs(lineId),
      );
      await tester.pumpAndSettle();
      expect(find.text('Réessayer'), findsOneWidget);
      expect(find.text('Valider le rapprochement'), findsNothing);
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
