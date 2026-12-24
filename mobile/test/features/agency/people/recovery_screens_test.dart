import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/recovery/models/open_case_target.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/agency_people_api.dart';
import '../../../helpers/agency_people_harness.dart';
import '../../../helpers/agency_tenants_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/harness.dart';

Finder _field(String hint) => find.byWidgetPredicate(
  (w) => w is TextField && w.decoration?.hintText == hint,
);

Future<(Harness, PeopleApi)> _case(
  WidgetTester tester, {
  PeopleApi? server,
  int tab = 0,
}) => openPeople(
  tester,
  path: RouteName.agencyRecoveryCase,
  arguments: ResourceArgs(recoveryCaseId, tab: tab),
  server: server,
);

Map<String, Object?> _caseWith(String fixture, {String? status}) {
  final body = apiObject(fixture);
  if (status != null) {
    (body['data']! as Map<String, Object?>)['status'] = status;
  }
  return body;
}

void main() {
  group('recouvrement', () {
    testWidgets('créances à relancer : retard, total, relance de masse', (
      tester,
    ) async {
      final (app, _) = await openPeople(
        tester,
        path: RouteName.agencyRecoveryHome,
      );
      expect(find.text('Camille Hernandez'), findsOneWidget);
      expect(find.textContaining('16 jours de retard'), findsWidgets);
      expect(find.text('Relancer 1 locataire'), findsOneWidget);
      await tapLabel(tester, 'Relancer 1 locataire');
      expect(find.text('Envoyer les relances'), findsOneWidget);
      expect(writesOf(app), isEmpty);
      await tapLabel(tester, 'Envoyer les relances');
      final post = writesOf(app).single;
      expect(post.path, '/org/$agencyOrgId/recovery/reminders');
      expect(post.headers!['Idempotency-Key'], isNotEmpty);
      expect(find.text('Relances traitées.'), findsOneWidget);
    });

    testWidgets('comptable : pas de relance de masse', (tester) async {
      await openPeople(
        tester,
        path: RouteName.agencyRecoveryHome,
        server: PeopleApi()..roles = 'agency/roles_accountant',
      );
      expect(find.text('Camille Hernandez'), findsOneWidget);
      expect(find.textContaining('Relancer 1'), findsNothing);
    });

    testWidgets('une créance ouvre la dette du locataire', (tester) async {
      await openPeople(
        tester,
        path: RouteName.agencyRecoveryHome,
        server: TenantsApi(),
      );
      await tapLabel(tester, 'Camille Hernandez');
      expect(find.text('AV-2026-0001'), findsOneWidget);
      expect(find.text('Actions et relances'), findsOneWidget);
    });

    testWidgets('onglet dossiers : liste et ouverture', (tester) async {
      final server = PeopleApi()..casesList = apiFixture('agency/people/cases');
      await openPeople(
        tester,
        path: RouteName.agencyRecoveryHome,
        server: server,
      );
      await tapLabel(tester, 'Dossiers');
      expect(find.textContaining('RC-2026-0001'), findsOneWidget);
      await tapLabel(tester, 'Camille Hernandez');
      expect(find.text('RC-2026-0001'), findsWidgets);
      expect(
        find.text('Créances du dossier (1)', skipOffstage: false),
        findsOneWidget,
      );
    });

    testWidgets('onglet dossiers vide : consigne', (tester) async {
      await openPeople(tester, path: RouteName.agencyRecoveryHome);
      await tapLabel(tester, 'Dossiers');
      expect(
        find.textContaining('Aucun dossier de recouvrement'),
        findsOneWidget,
      );
    });

    testWidgets('balance âgée : tranches et baux', (tester) async {
      await openPeople(tester, path: RouteName.agencyAgedBalance);
      expect(find.text('Balance âgée'), findsOneWidget);
      expect(find.textContaining('BL-2026-71891'), findsOneWidget);
      expect(find.textContaining('Total échu'), findsOneWidget);
    });
  });

  group('ouverture d’un dossier', () {
    testWidgets('créances cochées, dossier ouvert puis affiché', (
      tester,
    ) async {
      final (app, _) = await openPeople(
        tester,
        path: RouteName.agencyRecoveryOpen,
        arguments: ItemArgs(OpenCaseTarget(tenantId, tenantLeaseId)),
      );
      expect(find.text('Créances à suivre'), findsOneWidget);
      expect(find.byType(CheckboxListTile), findsOneWidget);
      await tapLabel(tester, 'Ouvrir le dossier');
      final post = writesOf(app).single;
      expect(post.path, '/org/$agencyOrgId/recovery/cases');
      expect(post.body, {
        'lease_id': tenantLeaseId,
        'debtor_party_id': tenantId,
        'installment_ids': [peopleInstallmentId],
      });
      expect(find.text('Dossier ouvert.'), findsOneWidget);
      expect(find.text('RC-2026-0001'), findsWidgets);
    });

    testWidgets('tout décoché : ouverture impossible', (tester) async {
      final (app, _) = await openPeople(
        tester,
        path: RouteName.agencyRecoveryOpen,
        arguments: ItemArgs(OpenCaseTarget(tenantId, tenantLeaseId)),
      );
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();
      await tapLabel(tester, 'Ouvrir le dossier');
      expect(writesOf(app), isEmpty);
    });

    testWidgets('refus du serveur : message affiché, aucun dossier', (
      tester,
    ) async {
      final server = PeopleApi();
      server.script['POST /recovery/cases'] = [
        apiProblem('agency/problem_transition_invalid', status: 409),
      ];
      await openPeople(
        tester,
        path: RouteName.agencyRecoveryOpen,
        arguments: ItemArgs(OpenCaseTarget(tenantId, tenantLeaseId)),
        server: server,
      );
      await tapLabel(tester, 'Ouvrir le dossier');
      expect(find.text('Dossier ouvert.'), findsNothing);
      expect(find.text('Ouvrir le dossier'), findsOneWidget);
    });

    testWidgets('bail absent de la dette : erreur claire', (tester) async {
      await openPeople(
        tester,
        path: RouteName.agencyRecoveryOpen,
        arguments: ItemArgs(OpenCaseTarget(tenantId, bailiffId)),
      );
      expect(
        find.text('Ce bail ne figure plus dans la dette du locataire.'),
        findsOneWidget,
      );
    });

    testWidgets('argument manquant : écran d’erreur de route', (tester) async {
      await openPeople(tester, path: RouteName.agencyRecoveryOpen);
      expect(find.text('Ouvrir le dossier'), findsNothing);
    });
  });

  group('dossier', () {
    testWidgets('créances, diligences et dossier PDF', (tester) async {
      await _case(tester);
      expect(find.text('Ouvert'), findsOneWidget);
      expect(find.text('Créances du dossier (1)'), findsOneWidget);
      await tapLabel(tester, 'Diligences');
      expect(find.text('Plan d’apurement'), findsWidgets);
      await tapLabel(tester, 'Dossier PDF');
      expect(find.textContaining('Aucun dossier PDF généré'), findsOneWidget);
    });

    testWidgets('diligence : champs, envoi avec clé d’idempotence', (
      tester,
    ) async {
      final (app, _) = await _case(tester, tab: 1);
      await tapLabel(tester, 'Ajouter une diligence');
      await tapLabel(tester, 'Appel');
      await tester.enterText(
        _field('Ex. : message laissé, rappel prévu mardi'),
        'Promesse de paiement le 5 janvier',
      );
      await tapLabel(tester, 'Enregistrer');
      final post = writesOf(app).single;
      expect(
        post.path,
        '/org/$agencyOrgId/recovery/cases/$recoveryCaseId/acts',
      );
      final body = post.body! as Map<String, Object?>;
      expect(body['type'], 'call');
      expect(body['note'], 'Promesse de paiement le 5 janvier');
      expect(body['performed_on'], matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
      expect(post.headers!['Idempotency-Key'], isNotEmpty);
      expect(find.text('Diligence enregistrée.'), findsOneWidget);
    });

    testWidgets('note vide refusée sans requête', (tester) async {
      final (app, _) = await _case(tester, tab: 1);
      await tapLabel(tester, 'Ajouter une diligence');
      await tapLabel(tester, 'Note');
      await tapLabel(tester, 'Enregistrer');
      expect(find.text('Une note doit contenir un texte.'), findsOneWidget);
      expect(writesOf(app), isEmpty);
    });

    testWidgets('diligence refusée par le serveur : message conservé', (
      tester,
    ) async {
      final server = PeopleApi();
      server.script['POST /recovery/cases/$recoveryCaseId/acts'] = [
        apiProblem('agency/problem_transition_invalid', status: 409),
      ];
      await _case(tester, tab: 1, server: server);
      await tapLabel(tester, 'Ajouter une diligence');
      await tapLabel(tester, 'Enregistrer');
      expect(find.text('Diligence enregistrée.'), findsNothing);
    });

    testWidgets('changement d’état : seules les transitions permises', (
      tester,
    ) async {
      final (app, _) = await _case(tester);
      await tapLabel(tester, 'État');
      expect(find.text('Plan d’apurement'), findsWidgets);
      expect(find.text('Clos'), findsOneWidget);
      expect(find.text('Irrécouvrable'), findsOneWidget);
      expect(find.text('Ouvert'), findsOneWidget);
      await tapLabel(tester, 'Continuer');
      final post = writesOf(app).single;
      expect(
        post.path,
        '/org/$agencyOrgId/recovery/cases/$recoveryCaseId/status',
      );
      expect(post.body, {'status': 'in_plan'});
    });

    testWidgets('irrécouvrable : confirmation, puis plus de modification', (
      tester,
    ) async {
      final (app, _) = await _case(tester);
      await tapLabel(tester, 'État');
      await tapLabel(tester, 'Irrécouvrable');
      await tapLabel(tester, 'Continuer');
      expect(
        find.textContaining('ne pourra plus être modifié'),
        findsOneWidget,
      );
      await tapLabel(tester, 'Revenir');
      expect(writesOf(app), isEmpty);
    });

    testWidgets('dossier clos : lecture seule', (tester) async {
      final server = PeopleApi()
        ..caseDetail = _caseWith('agency/people/case_open', status: 'closed');
      await _case(tester, server: server);
      expect(find.text('Clos'), findsOneWidget);
      expect(find.text('État'), findsNothing);
      expect(find.text('Ajouter des créances'), findsNothing);
    });

    testWidgets('comptable : aucune action d’écriture', (tester) async {
      await _case(
        tester,
        server: PeopleApi()..roles = 'agency/roles_accountant',
      );
      expect(find.text('État'), findsNothing);
      expect(find.text('Ajouter des créances'), findsNothing);
    });

    testWidgets('ajout de créances : aucune autre créance, message dit', (
      tester,
    ) async {
      await _case(tester);
      await tapLabel(tester, 'Ajouter des créances');
      expect(
        find.text('Aucune autre créance impayée sur ce bail.'),
        findsOneWidget,
      );
    });

    testWidgets('dossier PDF : pièces, liens actif et révoqué', (tester) async {
      final server = PeopleApi()
        ..caseDetail = apiFixture('agency/people/case_with_bundle');
      await _case(tester, tab: 2, server: server);
      expect(find.text('EP-2026-0001'), findsOneWidget);
      expect(find.textContaining("Avis d'échéance"), findsOneWidget);
      expect(find.text('Ouvrir le PDF'), findsOneWidget);
      expect(find.textContaining('Lien actif'), findsWidgets);
      expect(find.textContaining('Lien révoqué'), findsWidgets);
    });

    testWidgets('génération du dossier PDF', (tester) async {
      final (app, _) = await _case(tester, tab: 2);
      await tapLabel(tester, 'Générer le dossier PDF');
      final post = writesOf(app).single;
      expect(
        post.path,
        '/org/$agencyOrgId/recovery/cases/$recoveryCaseId/bundles',
      );
      expect(find.text('Dossier PDF généré.'), findsOneWidget);
    });
  });

  group('transmission', () {
    PeopleApi withBundle() =>
        PeopleApi()..caseDetail = apiFixture('agency/people/case_with_bundle');

    testWidgets('commissaire de justice existant : lien envoyé', (
      tester,
    ) async {
      final (app, _) = await _case(tester, tab: 2, server: withBundle());
      await tapLabel(tester, 'Transmettre');
      await tapLabel(tester, '[TEST] Étude Martin mobile');
      await tapLabel(tester, '15 jours');
      await tapLabel(tester, 'Envoyer le lien');
      final post = writesOf(app).single;
      expect(
        post.path,
        '/org/$agencyOrgId/recovery/bundles/$recoveryBundleId/transmissions',
      );
      expect(post.body, {'recipient_party_id': bailiffId, 'valid_days': 15});
    });

    testWidgets('sans destinataire : refus local, aucune requête', (
      tester,
    ) async {
      final (app, _) = await _case(tester, tab: 2, server: withBundle());
      await tapLabel(tester, 'Transmettre');
      await tapLabel(tester, 'Envoyer le lien');
      expect(find.text('Choisissez un destinataire.'), findsOneWidget);
      expect(writesOf(app), isEmpty);
    });

    testWidgets('aucun commissaire : création du contact puis envoi', (
      tester,
    ) async {
      final server = withBundle();
      server.script['GET /parties'] = [
        apiFixture('agency/people/category_empty'),
      ];
      final (app, _) = await _case(tester, tab: 2, server: server);
      await tapLabel(tester, 'Transmettre');
      expect(
        find.textContaining('Aucun commissaire de justice'),
        findsOneWidget,
      );
      await tester.enterText(
        _field('Ex. : SCP Martin & associés'),
        '[TEST] Étude Martin mobile',
      );
      await tester.enterText(
        _field('Ex. : etude@martin-huissiers.fr'),
        'etude@martin-mobile.test',
      );
      await tapLabel(tester, 'Enregistrer le contact');
      final created = writesOf(app).single;
      expect(created.path, '/org/$agencyOrgId/parties');
      final body = created.body! as Map<String, Object?>;
      expect(body['kind'], 'company');
      expect(body['contact_category_ids'], [bailiffTermId]);
      await tapLabel(tester, 'Envoyer le lien');
      expect(writesOf(app), hasLength(2));
      expect(
        (writesOf(app).last.body!
            as Map<String, Object?>)['recipient_party_id'],
        bailiffId,
      );
    });

    testWidgets('adresse e-mail invalide : message, aucune requête', (
      tester,
    ) async {
      final server = withBundle();
      server.script['GET /parties'] = [
        apiFixture('agency/people/category_empty'),
      ];
      final (app, _) = await _case(tester, tab: 2, server: server);
      await tapLabel(tester, 'Transmettre');
      await tester.enterText(_field('Ex. : SCP Martin & associés'), 'Étude');
      await tester.enterText(_field('Ex. : etude@martin-huissiers.fr'), 'x');
      await tapLabel(tester, 'Enregistrer le contact');
      expect(find.textContaining('adresse e-mail valide'), findsOneWidget);
      expect(writesOf(app), isEmpty);
    });
  });

  group('aucun débordement', () {
    for (final (name, path, args) in [
      ('recouvrement', RouteName.agencyRecoveryHome, null),
      ('balance âgée', RouteName.agencyAgedBalance, null),
      (
        'dossier',
        RouteName.agencyRecoveryCase,
        const ResourceArgs(recoveryCaseId),
      ),
      (
        'ouverture',
        RouteName.agencyRecoveryOpen,
        ItemArgs(OpenCaseTarget(tenantId, tenantLeaseId)),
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
}
