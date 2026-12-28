import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/kit/kit_fields.dart';
import 'package:eguardimmo/features/agency/leases/models/lease_action_args.dart';
import 'package:eguardimmo/features/agency/leases/screens/lease_screen.dart';
import 'package:eguardimmo/features/agency/shared/lookup_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'support/leases_api.dart';
import 'support/leases_harness.dart';

const _unit = UnitOption(
  id: unitId,
  reference: 'A12',
  propertyId: '01a1ef81-c400-7000-8000-0000000000d1',
  propertyName: 'Résidence Les Tilleuls',
  typeLabel: 'Appartement',
);

LeasesApi _server() => LeasesApi()..page = apiEmptyPage();

Future<Harness> _open(
  WidgetTester tester,
  LeasesApi server, {
  bool withUnit = true,
  Size size = const Size(390, 1600),
  double textScale = 1,
}) => openLeases(
  tester,
  server,
  path: RouteName.agencyLeaseForm,
  arguments: withUnit ? const LeaseFormArgs(unit: _unit) : null,
  size: size,
  textScale: textScale,
);

Finder _pickTenant() => find.text('Choisir un locataire');

Future<void> _chooseTenant(WidgetTester tester) async {
  await tapAndSettle(tester, _pickTenant());
  await tapAndSettle(tester, find.text('Awa Diallo').last);
}

Future<void> _toTenantStep(WidgetTester tester) async {
  await tapAndSettle(tester, find.text('Continuer'));
  expect(find.textContaining('Étape 2 sur 4'), findsOneWidget);
}

Future<void> _toTermsStep(WidgetTester tester) async {
  await _toTenantStep(tester);
  await _chooseTenant(tester);
  await tapAndSettle(tester, find.text('Continuer'));
  expect(find.textContaining('Étape 3 sur 4'), findsOneWidget);
}

Future<void> _toSummary(WidgetTester tester) async {
  await _toTermsStep(tester);
  await enterInto(tester, '0,00', '850');
  await tapAndSettle(tester, find.text('Continuer'));
  expect(find.textContaining('Étape 4 sur 4'), findsOneWidget);
}

void main() {
  group('nouveau contrat', () {
    testWidgets('le locataire reçu en argument est prérempli', (tester) async {
      await openLeases(
        tester,
        _server(),
        path: RouteName.agencyLeaseForm,
        arguments: const LeaseFormArgs(
          unit: _unit,
          tenant: PartyOption(
            id: '01a1ef81-c400-7000-8000-0000000000e7',
            name: 'Koffi Mensah',
            kind: 'person',
          ),
        ),
      );
      await _toTenantStep(tester);
      expect(find.text('Koffi Mensah'), findsOneWidget);
      expect(_pickTenant(), findsNothing);
    });

    testWidgets('étape 1 : remplir plus vite, types de bail et logement', (
      tester,
    ) async {
      await _open(tester, _server());
      expect(find.text('Nouveau contrat'), findsOneWidget);
      expect(
        find.textContaining('Étape 1 sur 4 · Bien et logement'),
        findsOneWidget,
      );
      expect(find.text('Dernier bail du lot'), findsOneWidget);
      expect(find.text('Bail vide type'), findsOneWidget);
      expect(find.text('Depuis un lead'), findsOneWidget);
      expect(find.text('Type de bail'), findsOneWidget);
      expect(find.text('Logement vide'), findsOneWidget);
      expect(
        find.text('Loi du 6 juillet 1989 · 3 ans · dépôt max. 1 mois'),
        findsOneWidget,
      );
      expect(find.text('Logement meublé'), findsOneWidget);
      expect(
        find.text('Loi du 6 juillet 1989 · 1 an · dépôt max. 2 mois'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Loi du 6 juillet 1989 · 1 à 10 mois · aucun dépôt · non renouvelable',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Parking ou garage seul · conditions libres'),
        findsOneWidget,
      );
      expect(find.text('Appartement A12'), findsOneWidget);
      expect(find.text('Résidence Les Tilleuls'), findsOneWidget);
      expect(find.text('Tous les biens'), findsOneWidget);
      expect(find.text('Continuer'), findsOneWidget);
      expect(find.text('Retour'), findsNothing);
    });

    testWidgets(
      'sans logement : types de bail expliqués et validation exacte',
      (tester) async {
        final server = _server();
        await _open(tester, server, withUnit: false);
        expect(find.text('Choisir un logement'), findsOneWidget);
        expect(
          find.textContaining('dépendent du pays du logement'),
          findsOneWidget,
        );
        expect(find.text('Logement vide'), findsNothing);
        await tapAndSettle(tester, find.text('Continuer'));
        expect(
          find.text('Veuillez sélectionner le logement concerné par ce bail.'),
          findsOneWidget,
        );
        expect(find.textContaining('Étape 1 sur 4'), findsOneWidget);
        expect(
          server.reads.where((c) => c.path.endsWith('/leases/regimes')),
          isEmpty,
        );
      },
    );

    testWidgets(
      'choisir un logement dans la feuille charge ses types de bail',
      (tester) async {
        final server = _server();
        await _open(tester, server, withUnit: false);
        await tapAndSettle(tester, find.text('Choisir un logement'));
        expect(find.text('Rechercher un logement'), findsOneWidget);
        expect(find.text('Résidence Les Tilleuls'), findsNWidgets(2));
        await tapAndSettle(tester, find.text('Appartement A12'));
        expect(find.text('Logement vide'), findsOneWidget);
        expect(
          server.reads
              .firstWhere((c) => c.path.endsWith('/leases/regimes'))
              .query,
          {'unit': unitId},
        );
      },
    );

    testWidgets('pays sans régime : message et poursuite impossible', (
      tester,
    ) async {
      final server = _server();
      server.script['GET /leases/regimes'] = [
        LeasesApi.refusal('problem_jurisdiction', status: 422),
      ];
      await _open(tester, server);
      expect(
        find.text(
          'Aucun régime de bail n’est disponible pour le pays de ce lot.',
        ),
        findsOneWidget,
      );
      await tapAndSettle(tester, find.text('Continuer'));
      expect(find.textContaining('Étape 1 sur 4'), findsOneWidget);
      expect(
        find.text(
          'Aucun régime de bail n’est disponible pour le pays de ce lot.',
        ),
        findsNWidgets(2),
      );
    });

    testWidgets('panne des régimes : message et réessai', (tester) async {
      final server = _server();
      server.script['GET /leases/regimes'] = [networkFailure()];
      await _open(tester, server);
      expect(find.text('Réessayer'), findsOneWidget);
      expect(find.text('Logement vide'), findsNothing);
      await tapAndSettle(tester, find.text('Réessayer'));
      expect(find.text('Logement vide'), findsOneWidget);
    });

    testWidgets('échec du chargement du catalogue : message et réessai', (
      tester,
    ) async {
      final server = _server();
      server.script['GET /catalog/vocabularies/lease_component/terms'] = [
        networkFailure(),
      ];
      await _open(tester, server);
      expect(find.text('Réessayer'), findsOneWidget);
      expect(find.text('Dernier bail du lot'), findsNothing);
      await tapAndSettle(tester, find.text('Réessayer'));
      expect(find.text('Dernier bail du lot'), findsOneWidget);
    });

    testWidgets('étape 2 : locataire obligatoire puis co-titulaires', (
      tester,
    ) async {
      await _open(tester, _server());
      await _toTenantStep(tester);
      expect(find.text('Retour'), findsOneWidget);
      expect(find.text('Nouveau locataire'), findsOneWidget);
      expect(find.text('Co-titulaires'), findsOneWidget);
      expect(
        find.text(
          'Aucun co-titulaire. Les quittances restent au nom du locataire principal.',
        ),
        findsOneWidget,
      );
      await tapAndSettle(tester, find.text('Continuer'));
      expect(find.text('Veuillez sélectionner un locataire.'), findsOneWidget);
      expect(find.textContaining('Étape 2 sur 4'), findsOneWidget);
      await _chooseTenant(tester);
      expect(find.text('Awa Diallo'), findsOneWidget);
      await tapAndSettle(
        tester,
        find.bySemanticsLabel('Ajouter un co-titulaire'),
      );
      expect(find.text('Ajouter un co-titulaire'), findsOneWidget);
      expect(find.text('Rechercher par nom…'), findsOneWidget);
      expect(find.text('Awa Diallo'), findsOneWidget);
      await tapAndSettle(tester, find.text('Koffi Mensah'));
      expect(find.text('Solidairement responsable du loyer'), findsOneWidget);
      await tapAndSettle(tester, find.bySemanticsLabel('Retirer Koffi Mensah'));
      expect(find.text('Solidairement responsable du loyer'), findsNothing);
    });

    testWidgets('recherche sans résultat dans la feuille de choix', (
      tester,
    ) async {
      final server = _server();
      await _open(tester, server);
      await _toTenantStep(tester);
      server.script['GET /parties'] = [apiEmptyPage()];
      await tapAndSettle(tester, _pickTenant());
      expect(find.text('Aucun résultat'), findsOneWidget);
      await tapAndSettle(tester, find.text('Fermer'));
      expect(find.text('Choisir un locataire'), findsOneWidget);
    });

    testWidgets('« Ajouter des détails » dévoile les champs facultatifs', (
      tester,
    ) async {
      await _open(tester, _server());
      await _toTenantStep(tester);
      expect(find.text('Garant (facultatif)'), findsNothing);
      await tapAndSettle(tester, find.bySemanticsLabel('Ajouter des détails'));
      expect(find.text('Garant (facultatif)'), findsOneWidget);
      expect(find.text('Prénom Nom'), findsOneWidget);
      expect(find.text('Plafond de garantie (EUR)'), findsOneWidget);
      expect(find.bySemanticsLabel('Ajouter des détails'), findsNothing);
    });

    testWidgets('étape 3 : conditions, validations et plafond du dépôt', (
      tester,
    ) async {
      await _open(tester, _server());
      await _toTermsStep(tester);
      expect(find.textContaining('Prise d’effet'), findsOneWidget);
      expect(find.text('1 déc. 2026'), findsOneWidget);
      expect(find.text('mois'), findsOneWidget);
      expect(find.textContaining('Loyer dû avant le'), findsOneWidget);
      expect(find.text('À échoir'), findsOneWidget);
      expect(find.text('Terme échu'), findsOneWidget);
      for (final (field, labels) in [
        (
          'Périodicité',
          ['Mensuelle', 'Trimestrielle', 'Semestrielle', 'Annuelle'],
        ),
        (
          'Mode de paiement',
          ['Virement', 'Prélèvement', 'Carte', 'Chèque', 'Espèces'],
        ),
      ]) {
        final picker = find.byWidgetPredicate(
          (w) => w is KitPickField && w.semanticLabel == field,
        );
        await tapAndSettle(tester, picker);
        for (final label in labels) {
          expect(find.text(label), findsWidgets, reason: label);
        }
        await tapAndSettle(tester, find.text(labels.first).last);
      }
      expect(find.text('Reconduction tacite'), findsOneWidget);
      expect(find.text('Reconduit à l’échéance, sauf congé'), findsOneWidget);
      await tapAndSettle(tester, find.text('Continuer'));
      expect(
        find.text('Veuillez renseigner le montant du loyer.'),
        findsOneWidget,
      );
      await enterInto(tester, '0,00', '850');
      await tapAndSettle(tester, find.bySemanticsLabel('Ajouter des détails'));
      expect(find.text('Plafond : 850,00\u00a0€'), findsOneWidget);
      await tester.enterText(find.byType(TextField).at(3), '900');
      await tester.pumpAndSettle();
      expect(find.textContaining('Dépôt maximal : 1 mois'), findsOneWidget);
      await tapAndSettle(tester, find.text('Continuer'));
      expect(find.textContaining('Étape 3 sur 4'), findsOneWidget);
      expect(find.text('Note interne'), findsOneWidget);
    });

    testWidgets('le bail mobilité interdit le dépôt et la reconduction', (
      tester,
    ) async {
      await _open(tester, _server());
      await tapAndSettle(tester, find.text('Bail mobilité'));
      await _toTermsStep(tester);
      expect(
        find.text('Non renouvelable pour un bail mobilité'),
        findsOneWidget,
      );
      await tapAndSettle(tester, find.bySemanticsLabel('Ajouter des détails'));
      expect(find.text('Dépôt interdit pour ce régime'), findsOneWidget);
    });

    testWidgets('étape 4 : récapitulatif, contrôles et création du brouillon', (
      tester,
    ) async {
      final server = _server();
      server.script['POST /leases'] = [
        {
          'data': {'id': leaseId, 'reference': 'BAIL-2026-0009'},
        },
      ];
      await _open(tester, server);
      await _toSummary(tester);
      expect(find.text('Créer le contrat'), findsOneWidget);
      expect(find.text('Contrôles avant création'), findsOneWidget);
      for (final label in [
        'Logement libre sur toute la période du bail',
        'Un locataire principal est désigné',
        'Un loyer est renseigné',
        'Dépôt de garantie conforme au plafond du régime',
        'Échéance entre le 1er et le 28 du mois',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('Awa Diallo'), findsOneWidget);
      expect(find.text('850,00\u00a0€ + 0,00\u00a0€'), findsOneWidget);
      expect(
        find.textContaining('Le bail est créé en brouillon'),
        findsOneWidget,
      );
      await tapAndSettle(tester, find.text('Créer le contrat'));
      final post = server.writesTo('POST', '${server.base}/leases').single;
      final body = post.body! as Map<String, Object?>;
      expect(body['starts_on'], '2026-12-01');
      expect(body['regime_key'], 'fr.residential.unfurnished');
      expect(
        find.text('Contrat BAIL-2026-0009 créé en brouillon'),
        findsOneWidget,
      );
      expect(find.text('Créer le contrat'), findsNothing);
      expect(find.byType(LeaseScreen), findsOneWidget);
    });

    testWidgets('logement occupé : contrôle en erreur et aucune création', (
      tester,
    ) async {
      final server = LeasesApi();
      await _open(tester, server);
      await _toSummary(tester);
      expect(find.text('Occupé par BAIL-2026-0001.'), findsOneWidget);
      await tapAndSettle(tester, find.text('Créer le contrat'));
      expect(
        find.text(
          'Corrigez les contrôles en erreur avant de créer le contrat.',
        ),
        findsWidgets,
      );
      expect(server.writesTo('POST', '${server.base}/leases'), isEmpty);
    });

    testWidgets('refus du serveur : message affiché, étape conservée', (
      tester,
    ) async {
      final server = _server();
      server.script['POST /leases'] = [
        LeasesApi.refusal('problem_validation', status: 422),
      ];
      await _open(tester, server);
      await _toSummary(tester);
      await tapAndSettle(tester, find.text('Créer le contrat'));
      expect(find.text('La date de début est invalide.'), findsWidgets);
      expect(find.textContaining('Étape 3 sur 4'), findsOneWidget);
    });

    testWidgets('« Retour » ramène à l’étape précédente', (tester) async {
      await _open(tester, _server());
      await _toTenantStep(tester);
      await tapAndSettle(tester, find.text('Retour'));
      expect(find.textContaining('Étape 1 sur 4'), findsOneWidget);
      expect(find.text('Retour'), findsNothing);
    });

    testWidgets('« Bail vide type » se défait avec « Annuler »', (
      tester,
    ) async {
      await _open(tester, _server());
      await _toTermsStep(tester);
      await enterInto(tester, '0,00', '777');
      await tapAndSettle(tester, find.text('Bail vide type'));
      expect(find.text('Modèle de l’agence appliqué.'), findsOneWidget);
      expect(find.text('777'), findsNothing);
      await tapAndSettle(tester, find.text('Annuler'));
      expect(find.text('Modèle de l’agence appliqué.'), findsNothing);
      expect(find.text('777'), findsOneWidget);
    });

    testWidgets('« Dernier bail du lot » sans logement : message exact', (
      tester,
    ) async {
      await _open(tester, _server(), withUnit: false);
      await tapAndSettle(tester, find.text('Dernier bail du lot'));
      expect(
        find.text('Veuillez sélectionner le logement concerné par ce bail.'),
        findsOneWidget,
      );
    });

    testWidgets('« Depuis un lead » liste les leads et reprend le loyer', (
      tester,
    ) async {
      await _open(tester, _server());
      await tapAndSettle(tester, find.text('Depuis un lead'));
      expect(find.text('Rechercher un lead'), findsOneWidget);
      expect(find.text('Jean Dupont'), findsOneWidget);
      await tapAndSettle(tester, find.text('Jean Dupont'));
      expect(
        find.text(
          'Rien à reprendre de ce lead : aucun contact correspondant ni prix mensuel.',
        ),
        findsWidgets,
      );
    });

    testWidgets('« Tous les biens » ouvre le choix de logement existant', (
      tester,
    ) async {
      final server = _server();
      server.script['GET /properties'] = [
        apiFixture('agency/leases/unit_choice_properties'),
      ];
      server.script['GET /units'] = [
        apiFixture('agency/leases/unit_choice_units'),
      ];
      server.script['GET /leases/occupancy'] = [
        apiFixture('agency/leases/unit_choice_occupancy'),
      ];
      await _open(tester, server);
      await tapAndSettle(tester, find.text('Tous les biens'));
      expect(find.text('Choisir le logement'), findsOneWidget);
    });

    testWidgets('« Nouveau locataire » ouvre le formulaire de locataire', (
      tester,
    ) async {
      await _open(tester, _server());
      await _toTenantStep(tester);
      await tapAndSettle(tester, find.text('Nouveau locataire'));
      expect(find.textContaining('Étape 2 sur 4'), findsNothing);
    });

    testWidgets('rôle en lecture seule : message et aucun pied', (
      tester,
    ) async {
      final server = _server()..roles = 'agency/roles_accountant';
      await _open(tester, server);
      expect(find.text('Lecture seule'), findsOneWidget);
      expect(find.text('Continuer'), findsNothing);
    });

    for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (320.0, 2.0)]) {
      testWidgets('aucun débordement à $width px, texte x$scale', (
        tester,
      ) async {
        final server = _server();
        await _open(tester, server, size: Size(width, 900), textScale: scale);
        expect(tester.takeException(), isNull);
        await _toTenantStep(tester);
        expect(tester.takeException(), isNull);
        await _chooseTenant(tester);
        await tapAndSettle(
          tester,
          find.bySemanticsLabel('Ajouter des détails'),
        );
        expect(tester.takeException(), isNull);
        await tapAndSettle(tester, find.text('Continuer'));
        expect(tester.takeException(), isNull);
        await enterInto(tester, '0,00', '850');
        expect(tester.takeException(), isNull);
        await tapAndSettle(tester, find.text('Continuer'));
        expect(find.text('Créer le contrat'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
