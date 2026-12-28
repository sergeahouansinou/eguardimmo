import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/leases/models/lease_action_args.dart';
import 'package:eguardimmo/features/agency/tenants/models/tenant_summary.dart';
import 'package:eguardimmo/features/agency/tenants/widgets/list/tenant_list_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/agency_people_api.dart';
import '../../../helpers/agency_people_harness.dart';
import '../../../helpers/agency_tenants_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/harness.dart';
import '../../../helpers/wheel.dart';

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
  server: server ?? TenantsApi(),
  size: size,
  textScale: textScale,
);

Finder _field(String hint) => find.byWidgetPredicate(
  (w) => w is TextField && w.decoration?.hintText == hint,
);

void main() {
  testWidgets('« Nouveau bail » depuis la fiche reprend le locataire', (
    tester,
  ) async {
    final (app, _) = await _detail(tester);
    await tapLabel(tester, 'Nouveau bail');
    expect(app.router.current.name, RouteName.agencyLeaseForm);
    final args = app.router.current.arguments! as LeaseFormArgs;
    expect(args.tenant?.id, tenantId);
    expect(args.tenant?.name, isNotEmpty);
  });

  testWidgets('« Créer un bail » depuis la liste reprend le locataire', (
    tester,
  ) async {
    final (app, _) = await openPeople(
      tester,
      path: tenantsPath,
      server: TenantsApi(),
    );
    final row = find.byWidgetPredicate(
      (w) => w is TenantListRow && w.tenant.standing == TenantStanding.noLease,
    );
    final tenant = tester.widget<TenantListRow>(row.first).tenant;
    await tapLabel(tester, tenant.name);
    await tapLabel(tester, 'Créer un bail');
    expect(app.router.current.name, RouteName.agencyLeaseForm);
    final args = app.router.current.arguments! as LeaseFormArgs;
    expect(args.tenant?.id, tenant.id);
  });

  group('liste des locataires', () {
    testWidgets('titre, compteurs, statuts et montant dû', (tester) async {
      await openPeople(tester, path: RouteName.agencyTenantsHome);
      expect(find.text('Camille Hernandez'), findsOneWidget);
      expect(
        find.textContaining('en retard de paiement', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Tous'), findsOneWidget);
      expect(find.text('En retard'), findsOneWidget);
      expect(find.textContaining('350'), findsWidgets);
      expect(find.byTooltip('Nouveau locataire'), findsOneWidget);
      expect(find.text('Rechercher un locataire…'), findsOneWidget);
    });

    testWidgets('comptable : pas de création', (tester) async {
      await openPeople(
        tester,
        path: RouteName.agencyTenantsHome,
        server: PeopleApi()..roles = 'agency/roles_accountant',
      );
      expect(find.text('Camille Hernandez'), findsOneWidget);
      expect(find.byTooltip('Nouveau locataire'), findsNothing);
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

    testWidgets('recherche sans résultat : état vide', (tester) async {
      await openPeople(tester, path: RouteName.agencyTenantsHome);
      await tester.enterText(
        _field('Rechercher un locataire…'),
        'zzzz introuvable',
      );
      await tester.pumpAndSettle();
      expect(find.text('Aucun locataire trouvé'), findsOneWidget);
      expect(
        find.text('Modifiez votre recherche ou le filtre.'),
        findsOneWidget,
      );
    });

    testWidgets('ligne dépliée : Fiche ouvre la fiche', (tester) async {
      await openPeople(
        tester,
        path: RouteName.agencyTenantsHome,
        server: TenantsApi(),
      );
      await tapLabel(tester, 'Camille Hernandez');
      expect(find.text('Quittances'), findsOneWidget);
      expect(find.text('Relancer'), findsOneWidget);
      await tapLabel(tester, 'Fiche');
      expect(find.text('Infos'), findsOneWidget);
      expect(find.text('Baux'), findsOneWidget);
    });

    testWidgets('relance depuis la liste : envoyée une fois, confirmée', (
      tester,
    ) async {
      final (app, _) = await openPeople(
        tester,
        path: RouteName.agencyTenantsHome,
      );
      await tapLabel(tester, 'Camille Hernandez');
      await tapLabel(tester, 'Relancer');
      final post = writesOf(app).single;
      expect(post.path, '/org/$agencyOrgId/recovery/reminders');
      final body = post.body! as Map<String, Object?>;
      expect(body['targets'], [
        {'lease_id': tenantLeaseId, 'party_id': tenantId},
      ]);
      expect(post.headers!['Idempotency-Key'], isNotEmpty);
      expect(find.text('Relance envoyée'), findsWidgets);
    });

    testWidgets('Quittances ouvre l’écran des quittances', (tester) async {
      await openPeople(
        tester,
        path: RouteName.agencyTenantsHome,
        server: TenantsApi(),
      );
      await tapLabel(tester, 'Camille Hernandez');
      await tapLabel(tester, 'Quittances');
      expect(find.text('Toutes'), findsOneWidget);
      expect(find.text('AV-2026-0001'), findsOneWidget);
    });
  });

  group('fiche locataire', () {
    testWidgets('en-tête, finances, raccourcis et cartes d’infos', (
      tester,
    ) async {
      await _detail(tester);
      expect(find.text('Camille Hernandez'), findsWidgets);
      expect(find.text('locataire.test@example.test'), findsWidgets);
      expect(find.text('En cours'), findsWidgets);
      expect(find.text('Total'), findsOneWidget);
      expect(find.text('Soldé'), findsOneWidget);
      expect(find.text('Impayé'), findsOneWidget);
      expect(find.text('Logement occupé'), findsOneWidget);
      for (final label in ['Appeler', 'E-mail', 'Encaisser', 'Nouveau bail']) {
        expect(find.text(label), findsWidgets);
      }
      expect(find.text('Informations personnelles'), findsOneWidget);
      expect(find.text('Quittance la plus récente'), findsOneWidget);
      expect(find.text('Derniers paiements'), findsOneWidget);
      expect(find.text('Fichier disponible'), findsOneWidget);
    });

    testWidgets('finances calculées sur les échéances émises', (tester) async {
      await _detail(tester);
      expect(find.textContaining('650'), findsWidgets);
      expect(find.textContaining('300'), findsWidgets);
      expect(find.textContaining('350'), findsWidgets);
    });

    testWidgets('baux : bail, dates et solde d’ouverture', (tester) async {
      await _detail(tester, tab: 1);
      expect(find.textContaining('Résidence Le Roux'), findsWidgets);
      expect(find.text('Initialiser le solde d’ouverture'), findsOneWidget);
    });

    testWidgets('quittances : liste et accès à Actions et relances', (
      tester,
    ) async {
      await _detail(tester, tab: 2);
      expect(find.text('AV-2026-0001'), findsOneWidget);
      expect(find.text('Impayée'), findsOneWidget);
      await tapLabel(tester, 'Actions et relances');
      expect(find.text('Toutes'), findsOneWidget);
    });

    testWidgets('paiements : liste et enregistrement', (tester) async {
      await _detail(tester, tab: 3);
      expect(find.textContaining('Virement'), findsOneWidget);
      expect(find.text('Enregistrer un paiement'), findsOneWidget);
    });

    testWidgets('documents : pièce d’identité et documents', (tester) async {
      await _detail(tester, tab: 4);
      expect(find.text('Document disponible'), findsOneWidget);
      expect(find.text('Remplacer la pièce'), findsOneWidget);
      expect(find.text('Attestation d’assurance.pdf'), findsOneWidget);
      expect(find.text('Pièce d’identité.pdf'), findsNothing);
    });

    testWidgets('documents : archivage confirmé puis envoyé', (tester) async {
      final (app, _) = await _detail(tester, tab: 4);
      await tester.tap(find.byTooltip('Archiver Attestation d’assurance.pdf'));
      await tester.pumpAndSettle();
      expect(find.text('Archiver ce document ?'), findsOneWidget);
      expect(writesOf(app), isEmpty);
      await tapLabel(tester, 'Archiver');
      final post = writesOf(app).single;
      expect(post.path, endsWith('/archive'));
    });

    testWidgets('documents : bibliothèque refusée, message d’indisponibilité', (
      tester,
    ) async {
      final server = TenantsApi()
        ..library = null
        ..script['GET /documents/library'] = [
          apiProblem('agency/documents/problem_role_forbidden', status: 403),
        ];
      await _detail(tester, tab: 4, server: server);
      expect(find.text('Documents indisponibles'), findsOneWidget);
    });

    testWidgets('fiche introuvable : message du serveur et reprise', (
      tester,
    ) async {
      final server = TenantsApi();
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
      ('baux', RouteName.agencyTenant, const ResourceArgs(tenantId, tab: 1)),
      (
        'quittances',
        RouteName.agencyTenantReceipts,
        const ResourceArgs(tenantId),
      ),
      (
        'documents',
        RouteName.agencyTenant,
        const ResourceArgs(tenantId, tab: 4),
      ),
      ('formulaire', RouteName.agencyTenantNew, null),
      (
        'modification',
        RouteName.agencyTenantEdit,
        const ResourceArgs(tenantId),
      ),
    ]) {
      for (final (width, scale) in [(320.0, 1.0), (375.0, 1.0), (320.0, 2.0)]) {
        testWidgets('$name à ${width.toInt()} px, texte x$scale', (
          tester,
        ) async {
          await openPeople(
            tester,
            path: path,
            arguments: args,
            server: TenantsApi(),
            size: Size(width, 700),
            textScale: scale,
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('formulaire de création', () {
    testWidgets('champs requis : rien n’est envoyé, messages exacts', (
      tester,
    ) async {
      final (app, _) = await openPeople(
        tester,
        path: RouteName.agencyTenantNew,
        server: TenantsApi(),
      );
      expect(find.text('Nouveau locataire'), findsWidgets);
      expect(find.text('Scanner la pièce'), findsOneWidget);
      expect(find.text('Coller un texte'), findsOneWidget);
      await tapLabel(tester, 'Ajouter le locataire');
      expect(
        find.text('Corrigez les champs signalés en rouge.'),
        findsOneWidget,
      );
      expect(writesOf(app), isEmpty);
    });

    testWidgets('coller un texte : champs remplis puis annulation', (
      tester,
    ) async {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async => call.method == 'Clipboard.getData'
            ? <String, Object?>{'text': 'Samson Kadja\nskadja@exemple.fr'}
            : null,
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await openPeople(
        tester,
        path: RouteName.agencyTenantNew,
        server: TenantsApi(),
      );
      await tapLabel(tester, 'Coller un texte');
      expect(
        find.text('3 informations trouvées dans le texte collé.'),
        findsOneWidget,
      );
      expect(find.text('skadja@exemple.fr'), findsOneWidget);
      await tapLabel(tester, 'Annuler');
      expect(find.text('skadja@exemple.fr'), findsNothing);
    });

    testWidgets('presse-papiers vide : avertissement', (tester) async {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async => null,
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await openPeople(
        tester,
        path: RouteName.agencyTenantNew,
        server: TenantsApi(),
      );
      await tapLabel(tester, 'Coller un texte');
      expect(
        find.text(
          'Le presse-papiers est vide : copiez d’abord le texte à coller.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('date de naissance choisie aux roulettes puis envoyée', (
      tester,
    ) async {
      final (app, _) = await openPeople(
        tester,
        path: RouteName.agencyTenantNew,
        server: TenantsApi(),
      );
      await tester.enterText(_field('Prénom du locataire'), 'Camille');
      await tester.enterText(_field('Nom du locataire'), 'Hernandez');
      await tester.enterText(
        _field('email@exemple.fr'),
        'camille@example.test',
      );
      await tester.pumpAndSettle();
      await tapLabel(tester, 'jj/mm/aaaa');
      await pickOnWheel(tester, DateTime(1988, 3, 5));
      expect(find.text('05/03/1988'), findsOneWidget);
      await tapLabel(tester, 'Créer quand même');
      await tapLabel(tester, 'Ajouter le locataire');
      final post = writesOf(app)
          .firstWhere((call) => call.path == '/org/$agencyOrgId/parties');
      expect((post.body! as Map<String, Object?>)['birth_date'], '1988-03-05');
    });

    testWidgets('création : contenu envoyé, puis lien vers la fiche', (
      tester,
    ) async {
      final (app, _) = await openPeople(
        tester,
        path: RouteName.agencyTenantNew,
        server: TenantsApi(),
      );
      await tester.enterText(_field('Prénom du locataire'), 'Camille');
      await tester.enterText(_field('Nom du locataire'), 'Hernandez');
      await tester.enterText(
        _field('email@exemple.fr'),
        'camille@example.test',
      );
      await tester.pumpAndSettle();
      await tapLabel(tester, 'Ajouter le locataire');
      final post = writesOf(app)
          .firstWhere((call) => call.path == '/org/$agencyOrgId/parties');
      final body = post.body! as Map<String, Object?>;
      expect(body['kind'], 'person');
      expect(body['last_name'], 'Hernandez');
      expect(body['first_name'], 'Camille');
      expect(body['language'], 'fr');
      expect(body['contact_points'], [
        {'type': 'email', 'value': 'camille@example.test', 'primary': true},
      ]);
      expect(body.containsKey('allow_duplicate'), isFalse);
      expect(find.text('Voir la fiche du locataire'), findsOneWidget);
    });

    testWidgets('doublon renvoyé par le serveur : carte puis envoi confirmé', (
      tester,
    ) async {
      final server = TenantsApi();
      server.script['POST /parties'] = [
        apiProblem('agency/people/problem_party_duplicate', status: 409),
      ];
      final (app, _) = await openPeople(
        tester,
        path: RouteName.agencyTenantNew,
        server: server,
      );
      await tester.enterText(_field('Prénom du locataire'), 'Camille');
      await tester.enterText(_field('Nom du locataire'), 'Hernandez');
      await tester.enterText(
        _field('email@exemple.fr'),
        'camille@example.test',
      );
      await tester.pumpAndSettle();
      await tapLabel(tester, 'Ajouter le locataire');
      expect(find.text('Doublon possible'), findsOneWidget);
      expect(find.textContaining('allow_duplicate'), findsNothing);
      await tapLabel(tester, 'Créer quand même');
      await tapLabel(tester, 'Ajouter le locataire');
      final bodies = [
        for (final call in writesOf(app))
          if (call.path == '/org/$agencyOrgId/parties')
            call.body! as Map<String, Object?>,
      ];
      expect(bodies, hasLength(2));
      expect(bodies.last['allow_duplicate'], isTrue);
    });

    testWidgets('société : champs propres et pièce d’identité absente', (
      tester,
    ) async {
      await openPeople(
        tester,
        path: RouteName.agencyTenantNew,
        server: TenantsApi(),
      );
      expect(find.text('Joindre le scan de la pièce'), findsOneWidget);
      await tapLabel(tester, 'Société');
      expect(_field('Ex. COSYNIGHT SAS'), findsOneWidget);
      expect(find.text('Joindre le scan de la pièce'), findsNothing);
    });
  });

  group('formulaire de modification', () {
    testWidgets('fiche préremplie, lock_version envoyé', (tester) async {
      final (app, _) = await openPeople(
        tester,
        path: RouteName.agencyTenantEdit,
        arguments: const ResourceArgs(tenantId),
        server: TenantsApi(),
      );
      expect(find.text('Modifier le locataire'), findsOneWidget);
      expect(find.text('Pièce d’identité enregistrée'), findsOneWidget);
      expect(find.text('Archiver la fiche'), findsOneWidget);
      await tapLabel(tester, 'Sauvegarder');
      final patch = writesOf(app).firstWhere((c) => c.method == 'PATCH');
      expect(patch.path, '/org/$agencyOrgId/parties/$tenantId');
      final body = patch.body! as Map<String, Object?>;
      expect(body['lock_version'], isA<int>());
      expect(find.text('Modifications enregistrées'), findsOneWidget);
    });

    testWidgets('archivage : confirmation avant l’envoi', (tester) async {
      final (app, _) = await openPeople(
        tester,
        path: RouteName.agencyTenantEdit,
        arguments: const ResourceArgs(tenantId),
        server: TenantsApi(),
      );
      await tapLabel(tester, 'Archiver la fiche');
      expect(find.text('Archiver la fiche ?'), findsOneWidget);
      expect(writesOf(app), isEmpty);
    });
  });
}
