import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/widgets/app_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import 'support/visits_api.dart';
import 'support/visits_harness.dart';

Future<void> tapPlan(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Planifier une visite'));
  await tester.pumpAndSettle();
}

void main() {
  group('accueil des visites', () {
    testWidgets('affiche les visites à venir groupées par jour', (
      tester,
    ) async {
      final (_, server) = await openVisits(tester);
      expect(find.text('Visites'), findsWidgets);
      expect(find.text('Mme Koffi'), findsOneWidget);
      expect(find.text('M. Dossou'), findsOneWidget);
      expect(find.text('Mme Agbo'), findsOneWidget);
      expect(find.textContaining('Lundi 16 novembre'), findsOneWidget);
      expect(find.byTooltip('Planifier une visite'), findsOneWidget);
      expect(find.text('Demandes'), findsOneWidget);
      expect(server.writes, isEmpty);
    });

    testWidgets('l’onglet Passées liste les visites terminées', (tester) async {
      await openVisits(tester);
      await tapText(tester, 'Passées');
      expect(find.text('Mme Hounkpatin'), findsOneWidget);
      expect(find.text('M. Gbaguidi'), findsOneWidget);
      expect(find.text('Effectuée'), findsWidgets);
      expect(find.text('Absent'), findsWidgets);
    });

    testWidgets('une liste vide explique pourquoi', (tester) async {
      final server = VisitsApi()
        ..upcoming = fixture('window_empty')
        ..past = fixture('window_empty');
      await openVisits(tester, server: server);
      expect(
        find.text('Aucune visite planifiée sur cette période.'),
        findsOneWidget,
      );
    });

    testWidgets('« Voir plus loin » ajoute la fenêtre suivante', (
      tester,
    ) async {
      final (_, server) = await openVisits(tester);
      expect(find.text('M. Tossou'), findsNothing);
      await tapText(tester, 'Voir plus loin');
      expect(find.text('M. Tossou'), findsOneWidget);
      expect(server.upcomingNext, isNotNull);
    });

    testWidgets('une panne réseau propose de réessayer', (tester) async {
      final server = VisitsApi();
      server.script['GET /planning/events'] = [
        networkFailure(),
        networkFailure(),
      ];
      await openVisits(tester, server: server);
      expect(find.text('Réessayer'), findsWidgets);
    });
  });

  group('fiche visite', () {
    testWidgets('agenda → fiche → compte rendu', (tester) async {
      final (_, server) = await openVisits(tester);
      await tapText(tester, 'Mme Koffi');
      expect(find.text('Visite'), findsWidgets);
      expect(find.text('Résidence Roy · A12'), findsWidgets);
      expect(find.text('Mme Koffi'), findsWidgets);
      expect(find.text('Confirmer la visite'), findsOneWidget);

      server.event = fixture('event_done');
      await tester.tap(find.widgetWithText(AppButton, 'Compte rendu'));
      await tester.pumpAndSettle();
      expect(find.text('Compte rendu de visite'), findsOneWidget);
      await tester.enterText(
        fieldOf('Compte rendu'),
        'Très intéressée, revient samedi avec son mari.',
      );
      await tapText(tester, 'Enregistrer');

      final patch = server.writesTo('PATCH', server.eventPath).single;
      expect(bodyOf(patch.body), {
        'lock_version': 3,
        'visit_status': 'done',
        'visit_report': 'Très intéressée, revient samedi avec son mari.',
      });
      expect(find.text('Compte rendu enregistré.'), findsOneWidget);
      expect(find.textContaining('Très intéressée'), findsOneWidget);
    });

    testWidgets('confirmer : la visite passe à Confirmée', (tester) async {
      final (_, server) = await openVisits(
        tester,
        route: RouteName.agencyVisit,
        arguments: visitArgs(),
      );
      server.event = fixture('event_confirmed');
      await tapText(tester, 'Confirmer la visite');
      final patch = server.writesTo('PATCH', server.eventPath).single;
      expect(bodyOf(patch.body)['visit_status'], 'confirmed');
      expect(find.text('Visite confirmée.'), findsOneWidget);
      expect(find.text('Confirmer la visite'), findsNothing);
    });

    testWidgets('un 409 de version est expliqué sans écraser la fiche', (
      tester,
    ) async {
      final server = VisitsApi();
      final (_, _) = await openVisits(
        tester,
        server: server,
        route: RouteName.agencyVisit,
        arguments: visitArgs(),
      );
      server.script['PATCH /planning/events/$visitId'] = [
        VisitsApi.refusal('problem_version_conflict', status: 409),
      ];
      server.event = fixture('event_confirmed');
      await tapText(tester, 'Confirmer la visite');
      expect(find.textContaining('modifiée entre-temps'), findsOneWidget);
    });

    testWidgets('annuler demande confirmation puis appelle /cancel', (
      tester,
    ) async {
      final (_, server) = await openVisits(
        tester,
        route: RouteName.agencyVisit,
        arguments: visitArgs(),
      );
      server.event = fixture('event_cancelled');
      await tapText(tester, 'Annuler la visite');
      expect(find.text('Annuler cette visite ?'), findsOneWidget);
      expect(server.writes, isEmpty);
      await tapText(tester, 'Conserver la visite');
      expect(server.writes, isEmpty);
      await tapText(tester, 'Annuler la visite');
      await tester.tap(
        find.widgetWithText(AppButton, 'Annuler la visite').last,
      );
      await tester.pumpAndSettle();
      expect(
        server.writesTo('POST', '${server.eventPath}/cancel'),
        hasLength(1),
      );
    });

    testWidgets('une visite annulée n’offre plus d’action', (tester) async {
      final server = VisitsApi()..event = fixture('event_cancelled');
      await openVisits(
        tester,
        server: server,
        route: RouteName.agencyVisit,
        arguments: visitArgs(),
      );
      expect(find.text('Confirmer la visite'), findsNothing);
      expect(find.text('Saisir le compte rendu'), findsNothing);
      expect(find.text('Annuler la visite'), findsNothing);
    });

    testWidgets('visite en journée entière sans prospect ni lot', (
      tester,
    ) async {
      final server = VisitsApi()..event = fixture('event_all_day_no_prospect');
      await openVisits(
        tester,
        server: server,
        route: RouteName.agencyVisit,
        arguments: visitArgs(),
      );
      expect(find.text('Non renseigné'), findsWidgets);
      expect(find.text('Aucun bien associé'), findsOneWidget);
    });
  });

  group('formulaire de visite', () {
    testWidgets('un nom manquant est signalé sous le champ, sans appel', (
      tester,
    ) async {
      final (_, server) = await openVisits(tester);
      await tapPlan(tester);
      expect(find.text('Planifier une visite'), findsWidgets);
      await tapText(tester, 'Planifier');
      expect(find.text('Indiquez le nom du prospect.'), findsOneWidget);
      expect(server.writes, isEmpty);
    });

    testWidgets('une 422 du serveur s’affiche sous les champs concernés', (
      tester,
    ) async {
      final (_, server) = await openVisits(tester);
      await tapPlan(tester);
      await tester.enterText(fieldOf('Nom'), 'Mme Koffi');
      server.script['POST /planning/events'] = [
        VisitsApi.refusal('problem_validation_prospect', status: 422),
      ];
      await tapText(tester, 'Planifier');
      expect(find.text('Le nom du prospect est trop long.'), findsOneWidget);
      expect(find.text('La date est invalide.'), findsOneWidget);
      expect(server.writesTo('POST', server.planning), hasLength(1));
    });

    testWidgets('création réussie : retour à l’agenda et message', (
      tester,
    ) async {
      final (_, server) = await openVisits(tester);
      await tapPlan(tester);
      await tester.enterText(fieldOf('Nom'), 'Mme Koffi');
      await tapText(tester, 'Planifier');
      final post = server.writesTo('POST', server.planning).single;
      expect(bodyOf(post.body)['kind'], 'visit');
      expect(bodyOf(post.body)['start_time'], '10:00');
      expect(bodyOf(post.body)['duration_minutes'], 30);
      expect(find.text('Visite enregistrée.'), findsOneWidget);
      expect(find.text('Mme Koffi'), findsWidgets);
    });

    testWidgets('journée entière : l’heure et la durée disparaissent', (
      tester,
    ) async {
      final (_, server) = await openVisits(tester);
      await tapPlan(tester);
      expect(find.text('Heure'), findsOneWidget);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(find.text('Heure'), findsNothing);
      await tester.enterText(fieldOf('Nom'), 'Mme Koffi');
      await tapText(tester, 'Planifier');
      final post = server.writesTo('POST', server.planning).single;
      expect(bodyOf(post.body)['start_time'], isNull);
      expect(bodyOf(post.body)['duration_minutes'], isNull);
    });

    testWidgets('modifier : la saisie reprend la visite et envoie la version', (
      tester,
    ) async {
      final (_, server) = await openVisits(
        tester,
        route: RouteName.agencyVisit,
        arguments: visitArgs(),
      );
      await tapText(tester, 'Déplacer ou modifier');
      expect(find.text('Modifier la visite'), findsOneWidget);
      expect(find.text('Mme Koffi'), findsOneWidget);
      await tapText(tester, 'Enregistrer');
      final patch = server.writesTo('PATCH', server.eventPath).single;
      expect(bodyOf(patch.body)['lock_version'], 3);
      expect(bodyOf(patch.body)['prospect_name'], 'Mme Koffi');
    });
  });
}
