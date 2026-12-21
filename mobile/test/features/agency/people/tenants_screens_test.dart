import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/agency_people_api.dart';
import '../../../helpers/agency_people_harness.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/harness.dart';

Future<(Harness, PeopleApi)> _detail(
  WidgetTester tester, {
  PeopleApi? server,
  int tab = 0,
  Size size = const Size(390, 3600),
  double textScale = 1,
}) => openPeople(
  tester,
  path: RouteName.agencyTenant,
  arguments: ResourceArgs(tenantId, tab: tab),
  server: server,
  size: size,
  textScale: textScale,
);

void main() {
  group('liste des locataires', () {
    testWidgets('locataire avec bail et dette, contacts sans bail listés', (
      tester,
    ) async {
      await openPeople(tester, path: RouteName.agencyTenantsHome);
      expect(find.text('Camille Hernandez'), findsOneWidget);
      expect(find.text('Bail en cours'), findsOneWidget);
      expect(find.textContaining('350'), findsWidgets);
      expect(find.text('[TEST] Plomberie D'), findsOneWidget);
      expect(find.text('Sans bail'), findsNWidgets(2));
      expect(find.text('Nouveau'), findsOneWidget);
    });

    testWidgets('comptable : pas de création', (tester) async {
      await openPeople(
        tester,
        path: RouteName.agencyTenantsHome,
        server: PeopleApi()..roles = 'agency/roles_accountant',
      );
      expect(find.text('Camille Hernandez'), findsOneWidget);
      expect(find.text('Nouveau'), findsNothing);
    });

    testWidgets('échec de chargement : message et reprise', (tester) async {
      final server = PeopleApi();
      server.script['GET /parties'] = [
        apiProblem('agency/problem_role_forbidden', status: 403),
      ];
      await openPeople(
        tester,
        path: RouteName.agencyTenantsHome,
        server: server,
      );
      expect(find.text('Réessayer'), findsOneWidget);
      await tapLabel(tester, 'Réessayer');
      expect(find.text('Camille Hernandez'), findsOneWidget);
    });

    testWidgets('une ligne ouvre la fiche', (tester) async {
      await openPeople(tester, path: RouteName.agencyTenantsHome);
      await tapLabel(tester, 'Camille Hernandez');
      expect(find.text('Aperçu'), findsOneWidget);
      expect(find.text('Dette'), findsOneWidget);
    });
  });

  group('fiche locataire', () {
    testWidgets('aperçu : identité, coordonnées, accès locataire', (
      tester,
    ) async {
      await _detail(tester);
      expect(find.text('Camille Hernandez'), findsWidgets);
      expect(find.text('locataire.test@example.test'), findsOneWidget);
      expect(find.text('Compte relié'), findsOneWidget);
      expect(find.text('Révoquer l’accès'), findsOneWidget);
    });

    testWidgets('baux : bail, parties et solde', (tester) async {
      await _detail(tester, tab: 1);
      expect(find.text('BL-2026-71891'), findsOneWidget);
      expect(find.textContaining('Solde'), findsWidgets);
    });

    testWidgets('dette : créances, relance par notification confirmée', (
      tester,
    ) async {
      final (app, _) = await _detail(tester, tab: 2);
      expect(find.textContaining('350'), findsWidgets);
      expect(find.text('Relancer'), findsOneWidget);
      expect(find.text('Ouvrir un dossier'), findsOneWidget);
      await tapLabel(tester, 'Relancer');
      expect(find.text('Envoyer la relance'), findsOneWidget);
      expect(writesOf(app), isEmpty);
      await tapLabel(tester, 'Envoyer la relance');
      final post = writesOf(app).single;
      expect(post.path, '/org/$agencyOrgId/recovery/reminders');
      final body = post.body! as Map<String, Object?>;
      expect(body['targets'], [
        {'lease_id': tenantLeaseId, 'party_id': tenantId},
      ]);
      expect(post.headers!['Idempotency-Key'], isNotEmpty);
      expect(find.text('Relance envoyée'), findsOneWidget);
    });

    testWidgets('dette : relance annulée, aucune requête', (tester) async {
      final (app, _) = await _detail(tester, tab: 2);
      await tapLabel(tester, 'Relancer');
      await tapLabel(tester, 'Revenir');
      expect(writesOf(app), isEmpty);
    });

    testWidgets('dette : ouvrir un dossier mène à la sélection', (
      tester,
    ) async {
      await _detail(tester, tab: 2);
      await tapLabel(tester, 'Ouvrir un dossier');
      expect(find.text('Créances à suivre'), findsOneWidget);
      expect(find.text('Ouvrir le dossier'), findsOneWidget);
    });

    testWidgets('paiements et documents', (tester) async {
      await _detail(tester, tab: 3);
      expect(find.textContaining('Échéances'), findsOneWidget);
      expect(find.textContaining('Paiements reçus'), findsOneWidget);
      await tapLabel(tester, 'Documents');
      expect(find.textContaining('Avis d’échéance'), findsOneWidget);
      expect(find.textContaining('Quittances'), findsOneWidget);
    });

    testWidgets('comptable : relance et dossier non proposés', (tester) async {
      await _detail(
        tester,
        tab: 2,
        server: PeopleApi()..roles = 'agency/roles_accountant',
      );
      expect(find.text('Relancer'), findsNothing);
      expect(find.text('Ouvrir un dossier'), findsNothing);
    });

    testWidgets('fiche introuvable : message du serveur et reprise', (
      tester,
    ) async {
      final server = PeopleApi();
      server.script['GET /parties/$tenantId'] = [
        apiProblem('agency/problem_role_forbidden', status: 403),
      ];
      await _detail(tester, server: server);
      expect(find.text('Réessayer'), findsOneWidget);
    });
  });

  group('aucun débordement', () {
    for (final (name, path, args) in [
      ('liste', RouteName.agencyTenantsHome, null),
      ('fiche', RouteName.agencyTenant, const ResourceArgs(tenantId)),
      ('dette', RouteName.agencyTenant, const ResourceArgs(tenantId, tab: 2)),
      ('formulaire', RouteName.agencyTenantNew, null),
      (
        'modification',
        RouteName.agencyTenantEdit,
        const ResourceArgs(tenantId),
      ),
    ]) {
      testWidgets('$name à 320 px, texte agrandi', (tester) async {
        await openPeople(
          tester,
          path: path,
          arguments: args,
          size: const Size(320, 700),
          textScale: 1.6,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('formulaire', () {
    Finder field(String hint) => find.byWidgetPredicate(
      (w) => w is TextField && w.decoration?.hintText == hint,
    );

    testWidgets('champs requis : rien n’est envoyé', (tester) async {
      final (app, _) = await openPeople(
        tester,
        path: RouteName.agencyTenantNew,
      );
      await tapLabel(tester, 'Créer le locataire');
      expect(find.text('Ce champ est requis.'), findsNWidgets(2));
      expect(writesOf(app), isEmpty);
    });

    testWidgets('création : contenu envoyé, fiche renvoyée', (tester) async {
      final (app, _) = await openPeople(
        tester,
        path: RouteName.agencyTenantNew,
      );
      await tester.enterText(field('Ex. : Hernandez'), 'Hernandez');
      await tester.enterText(field('Ex. : Camille'), 'Camille');
      await tester.enterText(
        field('Ex. : camille.hernandez@example.com'),
        'camille@example.test',
      );
      await tapLabel(tester, 'Créer le locataire');
      final post = writesOf(app).single;
      expect(post.path, '/org/$agencyOrgId/parties');
      final body = post.body! as Map<String, Object?>;
      expect(body['kind'], 'person');
      expect(body['last_name'], 'Hernandez');
      expect(body['first_name'], 'Camille');
      expect(body['contact_points'], [
        {'type': 'email', 'value': 'camille@example.test', 'primary': true},
      ]);
      expect(body.containsKey('allow_duplicate'), isFalse);
    });

    testWidgets('doublon possible : confirmation puis envoi confirmé', (
      tester,
    ) async {
      final server = PeopleApi();
      server.script['POST /parties'] = [
        apiProblem('agency/people/problem_party_duplicate', status: 409),
      ];
      final (app, _) = await openPeople(
        tester,
        path: RouteName.agencyTenantNew,
        server: server,
      );
      await tester.enterText(field('Ex. : Hernandez'), 'Hernandez');
      await tester.enterText(field('Ex. : Camille'), 'Camille');
      await tapLabel(tester, 'Créer le locataire');
      expect(find.text('Doublon possible'), findsOneWidget);
      expect(find.textContaining('allow_duplicate'), findsNothing);
      expect(find.textContaining('ressemble à celui-ci'), findsOneWidget);
      await tapLabel(tester, 'Créer quand même');
      final bodies = [
        for (final call in writesOf(app)) call.body! as Map<String, Object?>,
      ];
      expect(bodies, hasLength(2));
      expect(bodies.last['allow_duplicate'], isTrue);
    });

    testWidgets('modification : fiche préremplie, lock_version envoyé', (
      tester,
    ) async {
      final (app, _) = await openPeople(
        tester,
        path: RouteName.agencyTenantEdit,
        arguments: const ResourceArgs(tenantId),
      );
      expect(find.text('Modifier le locataire'), findsOneWidget);
      await tapLabel(tester, 'Enregistrer');
      final patch = writesOf(app).firstWhere((c) => c.method == 'PATCH');
      expect(patch.path, '/org/$agencyOrgId/parties/$tenantId');
      final body = patch.body! as Map<String, Object?>;
      expect(body['lock_version'], isA<int>());
    });
  });
}
