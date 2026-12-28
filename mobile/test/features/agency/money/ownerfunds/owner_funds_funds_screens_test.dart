import 'package:eguardimmo/core/widgets/app_choice_chip.dart';
import 'package:eguardimmo/core/widgets/form_sheet.dart';
import 'package:eguardimmo/features/agency/money/money_route_names.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/models/fee_statement.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/models/payout_hold.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/models/payout_request.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/models/rows.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/ownerfunds_route_names.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fakes.dart';
import '../select_helper.dart';
import 'owner_funds_fixtures.dart';
import 'owner_funds_harness.dart';

List<RecordedCall> _posts(FakeApiClient api) =>
    api.calls.where((c) => c.method == 'POST').toList();

Finder _sheetField([int index = 0]) => find
    .descendant(of: find.byType(FormSheet), matching: find.byType(TextField))
    .at(index);

void main() {
  group('retenues', () {
    testWidgets('liste : retenue active nommée, 320 px et texte agrandi', (
      tester,
    ) async {
      await openScreen(tester, MoneyRoutes.holds, textScale: 1.6);
      expect(find.text('Claire Martin'), findsWidgets);
      expect(find.text('Poser une retenue'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('pose d’une réserve : saisie, confirmation, écriture', (
      tester,
    ) async {
      final server = OwnerFundsApi()..onWrite = (_) => {'data': holdJson()};
      final opened = await openScreen(
        tester,
        MoneyRoutes.holds,
        server: server,
      );
      await tester.tap(find.text('Poser une retenue'));
      await tester.pumpAndSettle();
      await choose(tester, 'Mandant', 'Claire Martin');
      await tester.tap(find.widgetWithText(AppChoiceChip, 'Réserve'));
      await tester.pumpAndSettle();
      await tester.enterText(_sheetField(), '500');
      await tester.tap(find.text('Continuer').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('Réserve'), findsWidgets);
      expect(_posts(opened.api), isEmpty);
      await tester.tap(find.text('Poser la retenue').last);
      await tester.pumpAndSettle();
      final post = _posts(opened.api).single;
      expect(post.path, '$fundsBase/holds');
      expect(post.body, containsPair('amount', 50000));
      expect(post.body, containsPair('kind', 'reserve'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('mandants indisponibles : aucune exception brute', (
      tester,
    ) async {
      final server = OwnerFundsApi();
      await openScreen(tester, MoneyRoutes.holds, server: server);
      server.failing.add('/reporting/funds/payouts');
      await tester.tap(find.text('Poser une retenue'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Mandants indisponibles'), findsOneWidget);
      expect(find.textContaining('Exception'), findsNothing);
    });

    testWidgets('réserve sans montant : refusée avant l’envoi', (tester) async {
      final opened = await openScreen(tester, MoneyRoutes.holds);
      await tester.tap(find.text('Poser une retenue'));
      await tester.pumpAndSettle();
      await choose(tester, 'Mandant', 'Claire Martin');
      await tester.tap(find.widgetWithText(AppChoiceChip, 'Réserve'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuer').last);
      await tester.pumpAndSettle();
      expect(find.text('Saisissez le montant de la réserve.'), findsOneWidget);
      expect(_posts(opened.api), isEmpty);
    });

    testWidgets('fiche : levée confirmée puis envoyée', (tester) async {
      final server = OwnerFundsApi()
        ..onWrite = (_) => {'data': holdJson(released: true)};
      final opened = await openScreen(
        tester,
        OwnerFundsRoutes.hold,
        arguments: NamedArgs(PayoutHold.fromJson(holdJson()), 'Claire Martin'),
        server: server,
      );
      expect(find.text('Toiture à refaire'), findsOneWidget);
      await tester.tap(find.text('Lever la retenue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lever la retenue').last);
      await tester.pumpAndSettle();
      expect(
        _posts(opened.api).single.path,
        '$fundsBase/holds/$holdId/release',
      );
      expect(find.text('Levée'), findsOneWidget);
    });

    testWidgets('fiche : levée refusée sans 2FA, message clair affiché', (
      tester,
    ) async {
      final server = OwnerFundsApi()..onWrite = (_) => twoFactorRequired();
      await openScreen(
        tester,
        OwnerFundsRoutes.hold,
        arguments: NamedArgs(PayoutHold.fromJson(holdJson()), 'Claire Martin'),
        server: server,
      );
      await tester.tap(find.text('Lever la retenue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lever la retenue').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('double authentification'), findsOneWidget);
      expect(find.text('Lever la retenue'), findsOneWidget);
    });
  });

  group('honoraires', () {
    testWidgets('liste : honoraires nommés et filtre par mois', (tester) async {
      final opened = await openScreen(tester, MoneyRoutes.fees);
      expect(find.text('Claire Martin'), findsWidgets);
      expect(find.text('Simuler un barème'), findsOneWidget);
      await choose(tester, 'Mois', 'novembre 2026');
      final query = opened.api.calls
          .where((c) => c.path.endsWith('/owner-funds/fees'))
          .last
          .query!;
      expect(query['month'], '2026-11');
      expect(tester.takeException(), isNull);
    });

    testWidgets('fiche : base, honoraires et facture', (tester) async {
      await openScreen(
        tester,
        OwnerFundsRoutes.fee,
        arguments: NamedArgs(FeeStatement.fromJson(feeJson()), 'Claire Martin'),
      );
      expect(find.text('7,5 %'), findsOneWidget);
      expect(find.text('Non émise'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('simulation : barème prérempli, résultat du serveur', (
      tester,
    ) async {
      final server = OwnerFundsApi()..onWrite = (_) => simulationJson();
      final opened = await openScreen(
        tester,
        OwnerFundsRoutes.simulation,
        server: server,
      );
      expect(find.textContaining('Simulation seule'), findsOneWidget);
      await openSelector(tester, 'Mandat');
      await tester.tap(find.textContaining('MD-2026-004'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simuler'));
      await tester.pumpAndSettle();
      final post = _posts(opened.api).single;
      expect(post.body, containsPair('fee_basis_points', 800));
      expect(post.body, containsPair('fee_minimum_amount', 5000));
      expect(find.text('Résultat'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('simulation : taux invalide refusé avant l’envoi', (
      tester,
    ) async {
      final opened = await openScreen(tester, OwnerFundsRoutes.simulation);
      await openSelector(tester, 'Mandat');
      await tester.tap(find.textContaining('MD-2026-004'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '150');
      await tester.tap(find.text('Simuler'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Taux invalide'), findsOneWidget);
      expect(_posts(opened.api), isEmpty);
    });
  });

  group('fonds de tiers', () {
    testWidgets('couverture et apport à confirmer à 320 px', (tester) async {
      await openScreen(tester, MoneyRoutes.trust, textScale: 1.6);
      expect(find.text('Couverte'), findsOneWidget);
      expect(find.text('APPORT-1215'), findsOneWidget);
      expect(find.text('Déclarer un apport'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('couverture insuffisante signalée', (tester) async {
      final server = OwnerFundsApi()..coverage = coverageJson(covered: false);
      await openScreen(tester, MoneyRoutes.trust, server: server);
      expect(find.text('Insuffisante'), findsOneWidget);
    });

    testWidgets('confirmation d’un apport : montant rappelé puis écriture', (
      tester,
    ) async {
      final server = OwnerFundsApi()
        ..onWrite = (_) => {'data': depositJson(status: 'confirmed')};
      final opened = await openScreen(
        tester,
        MoneyRoutes.trust,
        server: server,
      );
      await tester.tap(find.text('APPORT-1215'));
      await tester.pumpAndSettle();
      expect(find.textContaining('vérifiez-le sur le relevé'), findsOneWidget);
      await tester.tap(find.text('Confirmer l’apport'));
      await tester.pumpAndSettle();
      expect(
        _posts(opened.api).single.path,
        '$fundsBase/trust/deposits/$depositId/confirm',
      );
    });

    testWidgets('déclaration d’un apport : référence obligatoire', (
      tester,
    ) async {
      final opened = await openScreen(tester, MoneyRoutes.trust);
      await tester.tap(find.text('Déclarer un apport'));
      await tester.pumpAndSettle();
      await tester.enterText(_sheetField(), '1000');
      await tester.tap(find.text('Continuer').last);
      await tester.pumpAndSettle();
      expect(find.text('Référence obligatoire'), findsOneWidget);
      expect(_posts(opened.api), isEmpty);
    });

    testWidgets('gestionnaire : aucune opération sur le compte de tiers', (
      tester,
    ) async {
      final server = OwnerFundsApi()
        ..roles = rolesJson(funds: 'prepare', sensitive: 'none');
      await openScreen(tester, MoneyRoutes.trust, server: server);
      expect(find.text('Déclarer un apport'), findsNothing);
      expect(find.text('Prélever des honoraires'), findsNothing);
      expect(find.textContaining('Lecture seule'), findsOneWidget);
    });

    testWidgets('clôture : étapes, bouton, confirmation et avertissements', (
      tester,
    ) async {
      final server = OwnerFundsApi()
        ..onWrite = (_) => {
          'data': periodJson('2026-11'),
          'warnings': ['Rapprochement ancien.'],
        };
      final opened = await openScreen(
        tester,
        OwnerFundsRoutes.closing,
        server: server,
      );
      expect(find.text('Loyers appelés'), findsOneWidget);
      expect(find.text('Clôturer novembre 2026'), findsOneWidget);
      await tester.tap(find.text('Clôturer novembre 2026'));
      await tester.pumpAndSettle();
      expect(find.textContaining('irréversible'), findsOneWidget);
      await tester.tap(find.text('Clôturer le mois'));
      await tester.pumpAndSettle();
      expect(_posts(opened.api).single.body, {'month': '2026-11'});
      expect(tester.takeException(), isNull);
    });

    testWidgets('clôture bloquée : motif affiché, pas de bouton', (
      tester,
    ) async {
      final server = OwnerFundsApi()
        ..closing = closingJson(blockers: ['trust_funds_gap']);
      await openScreen(tester, OwnerFundsRoutes.closing, server: server);
      expect(find.textContaining('ne couvrent pas'), findsOneWidget);
      expect(find.text('Clôturer novembre 2026'), findsNothing);
    });
  });

  group('comptes de reversement', () {
    testWidgets('liste : demande à valider nommée', (tester) async {
      await openScreen(tester, MoneyRoutes.payoutRequests, textScale: 1.6);
      expect(find.text('Claire Martin'), findsWidgets);
      expect(find.text('À valider'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('approbation : IBAN ressaisi, confirmation, écriture', (
      tester,
    ) async {
      final server = OwnerFundsApi()
        ..onWrite = (_) => {'data': requestJson(status: 'approved', lock: 3)};
      final opened = await openScreen(
        tester,
        OwnerFundsRoutes.request,
        arguments: NamedArgs(
          PayoutAccountRequest.fromJson(requestJson()),
          'Claire Martin',
        ),
        server: server,
      );
      await tester.tap(find.text('Approuver'));
      await tester.pumpAndSettle();
      await tester.enterText(
        _sheetField(),
        'fr76 3000 6000 0112 3456 7890 189',
      );
      await tester.enterText(_sheetField(1), 'Claire Martin');
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();
      expect(find.textContaining('IBAN se terminant par 0189'), findsOneWidget);
      await tester.tap(find.text('Approuver le compte'));
      await tester.pumpAndSettle();
      final post = _posts(opened.api).single;
      expect(post.body, containsPair('iban', 'FR7630006000011234567890189'));
      expect(post.body, containsPair('lock_version', 2));
      expect(find.text('Approuvée'), findsOneWidget);
    });

    testWidgets('IBAN invalide : refusé avant l’envoi', (tester) async {
      final opened = await openScreen(
        tester,
        OwnerFundsRoutes.request,
        arguments: NamedArgs(
          PayoutAccountRequest.fromJson(requestJson()),
          'Claire Martin',
        ),
      );
      await tester.tap(find.text('Approuver'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();
      expect(find.textContaining('IBAN complet'), findsOneWidget);
      expect(_posts(opened.api), isEmpty);
    });

    testWidgets('refus : motif obligatoire de 3 caractères', (tester) async {
      final opened = await openScreen(
        tester,
        OwnerFundsRoutes.request,
        arguments: NamedArgs(
          PayoutAccountRequest.fromJson(requestJson()),
          'Claire Martin',
        ),
      );
      await tester.tap(find.text('Refuser'));
      await tester.pumpAndSettle();
      await tester.enterText(_sheetField(), 'ab');
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();
      expect(find.textContaining('3 caractères'), findsOneWidget);
      expect(_posts(opened.api), isEmpty);
    });
  });
}
