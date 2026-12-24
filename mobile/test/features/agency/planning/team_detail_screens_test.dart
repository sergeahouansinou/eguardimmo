import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/planning/planning_route_names.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'planning_api.dart';
import 'planning_fixtures.dart';
import 'planning_harness.dart';

Future<(Harness, PlanningApi)> _open(
  WidgetTester tester,
  String route,
  String id, {
  PlanningApi? server,
  Size size = const Size(390, 1600),
  double textScale = 1,
}) => openPlanning(
  tester,
  route,
  arguments: ResourceArgs(id),
  server: server,
  size: size,
  textScale: textScale,
);

Future<void> _confirm(WidgetTester tester, String action, String yes) async {
  await tapText(tester, action);
  await tester.tap(find.text(yes));
  await tester.pumpAndSettle();
}

void main() {
  group('fiche de service', () {
    testWidgets('service publié : informations, récurrence, affectations', (
      tester,
    ) async {
      await _open(tester, PlanningRoutes.service, serviceId);
      for (final text in [
        'Service du matin',
        'SRV-0001',
        'Publié',
        '07:00 - 15:00',
        '#7FB8C7',
        'Agence Test',
        'Récurrence',
        'Oui',
        'Accueil et état des lieux du matin.',
        'Affectations (2)',
        '2 affectation(s) au planning.',
        'Supprimer le service',
      ]) {
        expect(find.text(text), findsWidgets, reason: text);
      }
      expect(find.text('Publier le service'), findsNothing);
    });

    testWidgets('brouillon : Publier le service, note et pas d’affectations', (
      tester,
    ) async {
      await _open(tester, PlanningRoutes.service, draftServiceId);
      expect(find.text('Publier le service'), findsOneWidget);
      expect(find.textContaining('Publiez ce service'), findsOneWidget);
      expect(find.textContaining('Affectations ('), findsNothing);
    });

    testWidgets('publier : confirmation, POST, fiche relue', (tester) async {
      final (app, _) = await _open(
        tester,
        PlanningRoutes.service,
        draftServiceId,
      );
      await tapText(tester, 'Publier le service');
      expect(find.textContaining('Publier ce service ?'), findsOneWidget);
      expect(callsOf(app, 'POST'), isEmpty);
      await tester.tap(find.text('Oui, continuer'));
      await tester.pumpAndSettle();
      expect(
        callsOf(app, 'POST').single.path,
        '$planning/services/$draftServiceId/publish',
      );
      expect(find.text('Service publié avec succès'), findsOneWidget);
      expect(app.api.calls.last.method, 'GET');
    });

    testWidgets('publication refusée : message du serveur en toast', (
      tester,
    ) async {
      final server = PlanningApi()
        ..script['POST /planning/services/$draftServiceId/publish'] = [
          apiProblem('agency/planning/problem_service_not_draft', status: 409),
        ];
      await _open(
        tester,
        PlanningRoutes.service,
        draftServiceId,
        server: server,
      );
      await _confirm(tester, 'Publier le service', 'Oui, continuer');
      expect(
        find.text('Seul un service en brouillon peut être publié.'),
        findsOneWidget,
      );
    });

    testWidgets('supprimer : DELETE puis « Service supprimé »', (tester) async {
      final (app, _) = await _open(
        tester,
        PlanningRoutes.service,
        draftServiceId,
      );
      await _confirm(tester, 'Supprimer le service', 'Oui, supprimer');
      final delete = callsOf(app, 'DELETE').single;
      expect(delete.path, '$planning/services/$draftServiceId');
      expect(find.text('Service supprimé'), findsWidgets);
      expect(find.text('Ce service n’existe plus.'), findsOneWidget);
      expect(find.text('Supprimer le service'), findsNothing);
    });

    testWidgets('annuler la confirmation : aucune écriture', (tester) async {
      final (app, _) = await _open(
        tester,
        PlanningRoutes.service,
        draftServiceId,
      );
      await tapText(tester, 'Supprimer le service');
      await tester.tap(find.text('Annuler').last);
      await tester.pumpAndSettle();
      expect(callsOf(app, 'DELETE'), isEmpty);
    });

    testWidgets('service introuvable : message « supprimé » sans réessai', (
      tester,
    ) async {
      final server = PlanningApi()
        ..script['GET /planning/services/$serviceId'] = [
          apiProblem('agency/planning/problem_service_not_found', status: 404),
        ];
      await _open(tester, PlanningRoutes.service, serviceId, server: server);
      expect(find.text('Service supprimé'), findsOneWidget);
      expect(find.text('Supprimer le service'), findsNothing);
    });

    testWidgets('panne réseau : Réessayer recharge la fiche', (tester) async {
      final server = PlanningApi()
        ..script['GET /planning/services/$serviceId'] = [networkFailure()];
      await _open(tester, PlanningRoutes.service, serviceId, server: server);
      expect(find.text('Chargement impossible'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('SRV-0001'), findsOneWidget);
    });

    testWidgets('comptable : lecture seule', (tester) async {
      final server = PlanningApi()..roles = 'agency/roles_accountant';
      await _open(
        tester,
        PlanningRoutes.service,
        draftServiceId,
        server: server,
      );
      expect(find.text('SRV-0002'), findsOneWidget);
      expect(find.text('Publier le service'), findsNothing);
      expect(find.text('Supprimer le service'), findsNothing);
    });

    testWidgets('« Affecter depuis le planning » ouvre le planning d’équipe', (
      tester,
    ) async {
      final (app, _) = await _open(tester, PlanningRoutes.service, serviceId);
      await tapText(tester, 'Affecter depuis le planning');
      expect(app.router.current.name, PlanningRoutes.team);
    });

    for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (320.0, 2.0)]) {
      testWidgets('${width.toInt()} px, texte ×$scale : aucun débordement', (
        tester,
      ) async {
        await _open(
          tester,
          PlanningRoutes.service,
          serviceId,
          size: Size(width, 2600),
          textScale: scale,
        );
        expect(find.text('SRV-0001'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('fiche d’affectation', () {
    testWidgets('affectation : collaborateur, service, notes', (tester) async {
      await _open(tester, PlanningRoutes.assignment, assignmentId);
      for (final text in [
        'Esther Sossoukpé',
        'Service du matin',
        '07:00 - 15:00',
        'Matin',
        'Assignée par',
        'Agence Test',
        'Notes',
        'Prévoir les clés du bâtiment B.',
        'Supprimer l’affectation',
      ]) {
        expect(find.text(text), findsWidgets, reason: text);
      }
    });

    testWidgets('« Voir le service » ouvre la fiche du service', (
      tester,
    ) async {
      final (app, _) = await _open(
        tester,
        PlanningRoutes.assignment,
        assignmentId,
      );
      await tapText(tester, 'Voir le service ›');
      expect(app.router.current.name, PlanningRoutes.service);
      expect((app.router.current.arguments! as ResourceArgs).id, serviceId);
    });

    testWidgets('supprimer : DELETE puis fiche disparue', (tester) async {
      final (app, _) = await _open(
        tester,
        PlanningRoutes.assignment,
        assignmentId,
      );
      await _confirm(tester, 'Supprimer l’affectation', 'Oui, supprimer');
      expect(
        callsOf(app, 'DELETE').single.path,
        '$planning/assignments/$assignmentId',
      );
      expect(find.text('Affectation supprimée'), findsWidgets);
      expect(find.text('Elle ne figure plus au planning.'), findsOneWidget);
    });

    testWidgets('suppression en panne réseau : fiche conservée', (
      tester,
    ) async {
      final server = PlanningApi()
        ..script['DELETE /planning/assignments/$assignmentId'] = [
          networkFailure(),
        ];
      await _open(
        tester,
        PlanningRoutes.assignment,
        assignmentId,
        server: server,
      );
      await _confirm(tester, 'Supprimer l’affectation', 'Oui, supprimer');
      expect(find.text('Elle ne figure plus au planning.'), findsNothing);
      expect(find.text('Supprimer l’affectation'), findsOneWidget);
    });

    testWidgets('affectation déjà supprimée ailleurs', (tester) async {
      final server = PlanningApi()
        ..script['GET /planning/assignments/$assignmentId'] = [
          apiProblem(
            'agency/planning/problem_assignment_not_found',
            status: 404,
          ),
        ];
      await _open(
        tester,
        PlanningRoutes.assignment,
        assignmentId,
        server: server,
      );
      expect(find.text('Affectation supprimée'), findsOneWidget);
    });

    testWidgets('panne réseau : Réessayer', (tester) async {
      final server = PlanningApi()
        ..script['GET /planning/assignments/$assignmentId'] = [
          networkFailure(),
        ];
      await _open(
        tester,
        PlanningRoutes.assignment,
        assignmentId,
        server: server,
      );
      expect(find.text('Chargement impossible'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('Supprimer l’affectation'), findsOneWidget);
    });

    testWidgets('comptable : pas de suppression', (tester) async {
      final server = PlanningApi()..roles = 'agency/roles_accountant';
      await _open(
        tester,
        PlanningRoutes.assignment,
        assignmentId,
        server: server,
      );
      expect(find.text('Notes'), findsOneWidget);
      expect(find.text('Supprimer l’affectation'), findsNothing);
    });

    for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (320.0, 2.0)]) {
      testWidgets('${width.toInt()} px, texte ×$scale : aucun débordement', (
        tester,
      ) async {
        await _open(
          tester,
          PlanningRoutes.assignment,
          assignmentId,
          size: Size(width, 2600),
          textScale: scale,
        );
        expect(find.text('Notes'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('fiche d’indisponibilité', () {
    testWidgets('en attente : informations, motif, Approuver', (tester) async {
      await _open(tester, PlanningRoutes.unavailability, unavailabilityId);
      for (final text in [
        'Esther Sossoukpé',
        'Congé',
        'En attente',
        'Motif',
        'Congé de fin d’année',
        'Approuver',
        'Supprimer',
      ]) {
        expect(find.text(text), findsWidgets, reason: text);
      }
      expect(find.text('Approbation'), findsNothing);
    });

    testWidgets(
      'approuvée : lecture seule, approbateur, ni dock ni suppression',
      (tester) async {
        await _open(
          tester,
          PlanningRoutes.unavailability,
          approvedUnavailabilityId,
        );
        expect(find.text('Approuvée'), findsWidgets);
        expect(find.text('Approbation'), findsOneWidget);
        expect(find.text('Approuvée par'), findsOneWidget);
        expect(
          find.text('Une indisponibilité approuvée est en lecture seule.'),
          findsOneWidget,
        );
        expect(find.text('Approuver'), findsNothing);
        expect(find.text('Supprimer'), findsNothing);
      },
    );

    testWidgets('approuver : POST /approve puis fiche relue', (tester) async {
      final (app, _) = await _open(
        tester,
        PlanningRoutes.unavailability,
        unavailabilityId,
      );
      await _confirm(tester, 'Approuver', 'Oui, continuer');
      expect(
        callsOf(app, 'POST').single.path,
        '$planning/unavailabilities/$unavailabilityId/approve',
      );
      expect(find.text('Indisponibilité approuvée'), findsOneWidget);
      expect(app.api.calls.last.method, 'GET');
    });

    testWidgets('déjà approuvée (409) : message du serveur', (tester) async {
      final server = PlanningApi()
        ..script['POST /planning/unavailabilities/$unavailabilityId/approve'] =
            [
              apiProblem(
                'agency/planning/problem_unavailability_approved',
                status: 409,
              ),
            ];
      await _open(
        tester,
        PlanningRoutes.unavailability,
        unavailabilityId,
        server: server,
      );
      await _confirm(tester, 'Approuver', 'Oui, continuer');
      expect(
        find.text('Cette indisponibilité est déjà approuvée.'),
        findsOneWidget,
      );
      expect(find.text('Indisponibilité approuvée'), findsNothing);
    });

    testWidgets('supprimer : DELETE puis fiche disparue', (tester) async {
      final (app, _) = await _open(
        tester,
        PlanningRoutes.unavailability,
        unavailabilityId,
      );
      await _confirm(tester, 'Supprimer', 'Oui, supprimer');
      expect(
        callsOf(app, 'DELETE').single.path,
        '$planning/unavailabilities/$unavailabilityId',
      );
      expect(find.text('Indisponibilité supprimée'), findsWidgets);
    });

    testWidgets('introuvable : fiche disparue', (tester) async {
      final server = PlanningApi()
        ..script['GET /planning/unavailabilities/$unavailabilityId'] = [
          apiProblem(
            'agency/planning/problem_unavailability_not_found',
            status: 404,
          ),
        ];
      await _open(
        tester,
        PlanningRoutes.unavailability,
        unavailabilityId,
        server: server,
      );
      expect(find.text('Indisponibilité supprimée'), findsOneWidget);
    });

    testWidgets('panne réseau : Réessayer', (tester) async {
      final server = PlanningApi()
        ..script['GET /planning/unavailabilities/$unavailabilityId'] = [
          networkFailure(),
        ];
      await _open(
        tester,
        PlanningRoutes.unavailability,
        unavailabilityId,
        server: server,
      );
      expect(find.text('Chargement impossible'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('Approuver'), findsOneWidget);
    });

    testWidgets('comptable : aucune action', (tester) async {
      final server = PlanningApi()..roles = 'agency/roles_accountant';
      await _open(
        tester,
        PlanningRoutes.unavailability,
        unavailabilityId,
        server: server,
      );
      expect(find.text('Motif'), findsOneWidget);
      expect(find.text('Approuver'), findsNothing);
    });

    for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (320.0, 2.0)]) {
      testWidgets('${width.toInt()} px, texte ×$scale : aucun débordement', (
        tester,
      ) async {
        await _open(
          tester,
          PlanningRoutes.unavailability,
          approvedUnavailabilityId,
          size: Size(width, 2600),
          textScale: scale,
        );
        expect(find.text('Approbation'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
