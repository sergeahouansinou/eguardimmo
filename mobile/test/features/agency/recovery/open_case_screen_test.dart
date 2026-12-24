import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/recovery/models/open_case_target.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/harness.dart' show Harness;
import 'recovery_harness.dart';

Finder _search() => find.byWidgetPredicate(
  (w) =>
      w is TextField &&
      w.decoration?.hintText == 'Rechercher par prénom ou nom…',
);

Future<(Harness, RecoveryApi)> _open(
  WidgetTester tester, {
  Object? arguments,
  RecoveryApi? server,
  Size size = const Size(390, 3600),
  double textScale = 1,
}) => openRecovery(
  tester,
  path: RouteName.agencyRecoveryOpen,
  arguments: arguments,
  server: server,
  size: size,
  textScale: textScale,
);

Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(_search(), text);
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
}

Map<String, Object?> _accountWith({required bool inCase, bool empty = false}) {
  final body = apiObject('agency/people/account');
  final lease =
      ((body['data']! as Map<String, Object?>)['leases']! as List<Object?>)
              .first!
          as Map<String, Object?>;
  if (inCase) {
    lease['case'] = {
      'id': recoveryCaseId,
      'number': 'RC-2026-0001',
      'status': 'open',
      'closed_on': null,
      'procedure': false,
    };
  }
  if (empty) lease['receivables'] = <Object?>[];
  return body;
}

void main() {
  group('nouveau dossier (planche 161)', () {
    testWidgets('étape 1 : consigne, recherche de deux caractères minimum', (
      tester,
    ) async {
      final (app, _) = await _open(tester);
      expect(find.text('Nouveau dossier'), findsOneWidget);
      expect(find.text('1. Locataire'), findsOneWidget);
      expect(find.text('2. Créances impayées'), findsOneWidget);
      expect(find.text('Saisissez au moins 2 caractères.'), findsOneWidget);
      expect(find.text('Sélectionnez d’abord un locataire'), findsOneWidget);
      await _type(tester, 'C');
      expect(app.api.calls.where((c) => c.path.endsWith('/parties')), isEmpty);
      expect(find.text('Saisissez au moins 2 caractères.'), findsOneWidget);
      expect(find.text('Ouvrir le dossier'), findsNothing);
    });

    testWidgets('recherche : résultats avec initiales, requête q', (
      tester,
    ) async {
      final (app, _) = await _open(tester);
      await _type(tester, 'Cam');
      final search = app.api.calls.where(
        (c) => c.path.endsWith('/parties') && c.query?['q'] != null,
      );
      expect(search.single.query!['q'], 'Cam');
      expect(find.text('Camille Hernandez'), findsOneWidget);
      expect(find.text('CH'), findsOneWidget);
      expect(find.text('locataire.test@example.test'), findsOneWidget);
    });

    testWidgets('aucun résultat : message', (tester) async {
      await _open(tester);
      await _type(tester, 'zzz');
      expect(find.text('Aucun locataire trouvé'), findsOneWidget);
    });

    testWidgets('erreur de recherche : message et reprise', (tester) async {
      final server = RecoveryApi();
      server.script['GET /parties'] = [
        apiProblem('agency/problem_transition_invalid', status: 500),
      ];
      await _open(tester, server: server);
      await _type(tester, 'Cam');
      expect(find.text('Réessayer'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('Camille Hernandez'), findsOneWidget);
    });

    testWidgets('choisir un locataire affiche ses créances impayées', (
      tester,
    ) async {
      await _open(tester);
      await _type(tester, 'Cam');
      await tapText(tester, 'Camille Hernandez');
      expect(tapTarget('Changer de locataire'), findsOneWidget);
      expect(find.text('Loyer de décembre 2026'), findsOneWidget);
      expect(find.textContaining('Échue le 05 déc. 2026'), findsOneWidget);
      expect(find.textContaining('jours de retard'), findsOneWidget);
      expect(moneyText('350,00'), findsOneWidget);
      expect(find.text('Ouvrir le dossier'), findsNothing);
      expect(find.text('Créances retenues'), findsNothing);
    });

    testWidgets('cocher : récapitulatif, note, bouton ; décocher le retire', (
      tester,
    ) async {
      await _open(tester);
      await _type(tester, 'Cam');
      await tapText(tester, 'Camille Hernandez');
      await tapText(tester, 'Loyer de décembre 2026');
      expect(find.text('Créances retenues'), findsOneWidget);
      expect(find.text('1 créance'), findsOneWidget);
      expect(find.text('Montant du dossier'), findsOneWidget);
      expect(moneyText('350,00'), findsNWidgets(2));
      expect(
        find.text(
          'Une créance ne peut appartenir qu’à un seul dossier. '
          'La phase initiale est « Amiable ».',
        ),
        findsOneWidget,
      );
      expect(find.text('Ouvrir le dossier'), findsOneWidget);
      await tapText(tester, 'Loyer de décembre 2026');
      expect(find.text('Créances retenues'), findsNothing);
      expect(find.text('Ouvrir le dossier'), findsNothing);
    });

    testWidgets('ouvrir : requête exacte, message, dossier affiché', (
      tester,
    ) async {
      final (app, _) = await _open(tester);
      await _type(tester, 'Cam');
      await tapText(tester, 'Camille Hernandez');
      await tapText(tester, 'Loyer de décembre 2026');
      await tapText(tester, 'Ouvrir le dossier');
      final post = writesOf(app).single;
      expect(post.path, '/org/$agencyOrgId/recovery/cases');
      expect(post.body, {
        'lease_id': tenantLeaseId,
        'debtor_party_id': tenantId,
        'installment_ids': [peopleInstallmentId],
      });
      expect(find.textContaining('Dossier ouvert · 350,00'), findsOneWidget);
      expect(find.text('Historique des actions'), findsOneWidget);
    });

    testWidgets('refus du serveur : message, aucun dossier ouvert', (
      tester,
    ) async {
      final server = RecoveryApi();
      server.script['POST /recovery/cases'] = [
        apiProblem('agency/problem_transition_invalid', status: 409),
      ];
      await _open(tester, server: server);
      await _type(tester, 'Cam');
      await tapText(tester, 'Camille Hernandez');
      await tapText(tester, 'Loyer de décembre 2026');
      await tapText(tester, 'Ouvrir le dossier');
      expect(find.textContaining('Dossier ouvert'), findsNothing);
      expect(find.text('Ouvrir le dossier'), findsOneWidget);
      expect(find.text('Historique des actions'), findsNothing);
    });

    testWidgets(
      'changer de locataire : retour à la recherche, sélection vidée',
      (tester) async {
        await _open(tester);
        await _type(tester, 'Cam');
        await tapText(tester, 'Camille Hernandez');
        await tapText(tester, 'Loyer de décembre 2026');
        await tester.tap(tapTarget('Changer de locataire'));
        await tester.pumpAndSettle();
        expect(find.text('Sélectionnez d’abord un locataire'), findsOneWidget);
        expect(find.text('Ouvrir le dossier'), findsNothing);
        expect(_search(), findsOneWidget);
      },
    );

    testWidgets('créance déjà en dossier : badge, non sélectionnable', (
      tester,
    ) async {
      final server = RecoveryApi()
        ..script['GET /recovery/debtors/$tenantId/account'] = [
          _accountWith(inCase: true),
        ];
      await _open(tester, server: server);
      await _type(tester, 'Cam');
      await tapText(tester, 'Camille Hernandez');
      expect(find.text('Déjà en dossier RC-2026-0001'), findsOneWidget);
      await tapText(tester, 'Loyer de décembre 2026');
      expect(find.text('Créances retenues'), findsNothing);
      expect(find.text('Ouvrir le dossier'), findsNothing);
    });

    testWidgets('locataire à jour : état vide', (tester) async {
      final server = RecoveryApi()
        ..script['GET /recovery/debtors/$tenantId/account'] = [
          _accountWith(inCase: false, empty: true),
        ];
      await _open(tester, server: server);
      await _type(tester, 'Cam');
      await tapText(tester, 'Camille Hernandez');
      expect(find.text('Aucune créance impayée'), findsOneWidget);
      expect(
        find.text('Ce locataire est à jour de ses échéances.'),
        findsOneWidget,
      );
    });

    testWidgets('erreur de chargement des créances : message et reprise', (
      tester,
    ) async {
      final server = RecoveryApi()
        ..script['GET /recovery/debtors/$tenantId/account'] = [
          apiProblem('agency/problem_transition_invalid', status: 500),
        ];
      await _open(tester, server: server);
      await _type(tester, 'Cam');
      await tapText(tester, 'Camille Hernandez');
      expect(find.text('Réessayer'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('Loyer de décembre 2026'), findsOneWidget);
    });
  });

  group('entrée depuis une dette', () {
    testWidgets('locataire et bail préselectionnés, créances cochées', (
      tester,
    ) async {
      final (app, _) = await _open(
        tester,
        arguments: ItemArgs(OpenCaseTarget(tenantId, tenantLeaseId)),
      );
      expect(find.text('Camille Hernandez'), findsOneWidget);
      expect(find.text('Créances retenues'), findsOneWidget);
      expect(find.text('Ouvrir le dossier'), findsOneWidget);
      await tapText(tester, 'Ouvrir le dossier');
      expect(writesOf(app).single.body, {
        'lease_id': tenantLeaseId,
        'debtor_party_id': tenantId,
        'installment_ids': [peopleInstallmentId],
      });
    });

    testWidgets('bail déjà en dossier : rien de coché', (tester) async {
      final server = RecoveryApi()
        ..script['GET /recovery/debtors/$tenantId/account'] = [
          _accountWith(inCase: true),
        ];
      await _open(
        tester,
        arguments: ItemArgs(OpenCaseTarget(tenantId, tenantLeaseId)),
        server: server,
      );
      expect(find.text('Créances retenues'), findsNothing);
      expect(find.text('Déjà en dossier RC-2026-0001'), findsOneWidget);
    });

    testWidgets('argument d’un autre type : écran d’erreur de route', (
      tester,
    ) async {
      await _open(tester, arguments: const ResourceArgs('x'));
      expect(find.text('1. Locataire'), findsNothing);
    });
  });

  group('mise en page', () {
    testWidgets('320 px, texte à 200 %, créance cochée', (tester) async {
      await _open(
        tester,
        arguments: ItemArgs(OpenCaseTarget(tenantId, tenantLeaseId)),
        size: const Size(320, 4000),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Créances retenues'), findsOneWidget);
    });
  });
}
