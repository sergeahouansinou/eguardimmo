import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'housekeeping_harness.dart';

Future<(Harness, HousekeepingApi)> _open(
  WidgetTester tester,
  String id, {
  HousekeepingApi? server,
  Size size = const Size(390, 2000),
  double textScale = 1,
}) => openHousekeeping(
  tester,
  taskRoute,
  arguments: ResourceArgs(id),
  server: server,
  size: size,
  textScale: textScale,
);

Future<void> _confirm(WidgetTester tester, String action) async {
  await tapText(tester, action);
  await tester.tap(find.text('Oui, continuer'));
  await tester.pumpAndSettle();
}

void main() {
  group('lecture', () {
    testWidgets('tâche en attente : résumé, informations, checklist, notes', (
      tester,
    ) async {
      await _open(tester, pendingTaskId);
      for (final text in [
        'Détail tâche',
        'HK-3FA201',
        'En attente',
        'Informations',
        'Hôtel du Parc · Lyon',
        'Chambre 2',
        'Affectation',
        'Esther Sossoukpé',
        'Checklist (0/3)',
        'Aérer la chambre',
        'Changer les draps',
        'Notes',
        'Client parti tôt, chambre à refaire.',
        'Démarrer la tâche',
        'Annuler la tâche',
      ]) {
        expect(find.text(text), findsWidgets, reason: text);
      }
      expect(find.text('Marquer comme terminée'), findsNothing);
    });

    testWidgets('tâche terminée : durée, inspection et réouverture', (
      tester,
    ) async {
      await _open(tester, completedTaskId);
      expect(find.text('Logement entier'), findsWidgets);
      expect(find.text('70 min'), findsOneWidget);
      expect(find.text('Non assigné'), findsWidgets);
      expect(find.text('Valider l’inspection'), findsOneWidget);
      expect(find.text('Réouvrir la tâche'), findsOneWidget);
      expect(find.text('Annuler la tâche'), findsNothing);
    });

    testWidgets('tâche inspectée : aucune action, mention de clôture', (
      tester,
    ) async {
      await _open(tester, inspectedTaskId);
      expect(find.text('Tâche inspectée et validée'), findsOneWidget);
      expect(find.text('Inspectée par'), findsOneWidget);
      expect(find.text('Aucun élément.'), findsOneWidget);
      expect(find.text('Démarrer la tâche'), findsNothing);
      expect(find.text('Valider l’inspection'), findsNothing);
    });

    testWidgets('tâche annulée : mention et aucune action', (tester) async {
      final server = HousekeepingApi()
        ..script['GET /housekeeping/tasks/$pendingTaskId'] = [
          apiFixture('agency/housekeeping/task_cancelled'),
        ];
      await _open(tester, pendingTaskId, server: server);
      expect(find.text('Tâche annulée'), findsWidgets);
      expect(find.text('Démarrer la tâche'), findsNothing);
      expect(find.text('Annuler la tâche'), findsNothing);
    });

    testWidgets('comptable : lecture seule, checklist non cochable', (
      tester,
    ) async {
      final server = HousekeepingApi()..roles = 'agency/roles_accountant';
      final (app, _) = await _open(tester, inProgressTaskId, server: server);
      expect(find.text('Marquer comme terminée'), findsNothing);
      expect(find.text('Annuler la tâche'), findsNothing);
      await tester.tap(find.text('Changer les draps'));
      await tester.pumpAndSettle();
      expect(callsOf(app, 'PATCH'), isEmpty);
    });
  });

  group('transitions', () {
    testWidgets('démarrer : confirmation puis POST start', (tester) async {
      final (app, _) = await _open(tester, pendingTaskId);
      await tapText(tester, 'Démarrer la tâche');
      expect(find.text('Démarrer cette tâche ?'), findsOneWidget);
      expect(callsOf(app, 'POST'), isEmpty);
      await tester.tap(find.text('Oui, continuer'));
      await tester.pumpAndSettle();
      expect(
        callsOf(app, 'POST').single.path,
        '$housekeeping/tasks/$pendingTaskId/start',
      );
      expect(find.text('Statut mis à jour'), findsOneWidget);
      expect(find.text('En cours'), findsWidgets);
      expect(find.text('Marquer comme terminée'), findsOneWidget);
    });

    testWidgets('refuser la confirmation : aucune écriture', (tester) async {
      final (app, _) = await _open(tester, pendingTaskId);
      await tapText(tester, 'Démarrer la tâche');
      await tester.tap(find.text('Annuler').last);
      await tester.pumpAndSettle();
      expect(callsOf(app, 'POST'), isEmpty);
    });

    testWidgets('terminer : POST complete', (tester) async {
      final (app, _) = await _open(tester, inProgressTaskId);
      await _confirm(tester, 'Marquer comme terminée');
      expect(
        callsOf(app, 'POST').single.path,
        '$housekeeping/tasks/$inProgressTaskId/complete',
      );
      expect(find.text('Valider l’inspection'), findsOneWidget);
    });

    testWidgets('valider l’inspection : POST inspect', (tester) async {
      final (app, _) = await _open(tester, completedTaskId);
      await _confirm(tester, 'Valider l’inspection');
      expect(
        callsOf(app, 'POST').single.path,
        '$housekeeping/tasks/$completedTaskId/inspect',
      );
      expect(find.text('Inspection validée'), findsOneWidget);
      expect(find.text('Tâche inspectée et validée'), findsOneWidget);
    });

    testWidgets('réouvrir : POST reopen', (tester) async {
      final (app, _) = await _open(tester, completedTaskId);
      await _confirm(tester, 'Réouvrir la tâche');
      expect(
        callsOf(app, 'POST').single.path,
        '$housekeeping/tasks/$completedTaskId/reopen',
      );
    });

    testWidgets('annuler : POST cancel', (tester) async {
      final (app, _) = await _open(tester, pendingTaskId);
      await _confirm(tester, 'Annuler la tâche');
      expect(
        callsOf(app, 'POST').single.path,
        '$housekeeping/tasks/$pendingTaskId/cancel',
      );
      expect(find.text('Tâche annulée'), findsWidgets);
    });

    testWidgets('transition refusée (409) : message du serveur, fiche relue', (
      tester,
    ) async {
      final server = HousekeepingApi()
        ..script['POST /housekeeping/tasks/$pendingTaskId/start'] = [
          apiProblem(
            'agency/housekeeping/problem_invalid_transition',
            status: 409,
          ),
        ];
      final (app, _) = await _open(tester, pendingTaskId, server: server);
      await _confirm(tester, 'Démarrer la tâche');
      expect(
        find.text(
          'Le statut actuel de cette tâche ne permet pas cette action : rechargez-la.',
        ),
        findsOneWidget,
      );
      expect(app.api.calls.last.method, 'GET');
    });
  });

  group('checklist', () {
    testWidgets('cocher un élément : PATCH puis avancement mis à jour', (
      tester,
    ) async {
      final (app, _) = await _open(tester, inProgressTaskId);
      expect(find.text('Checklist (1/3)'), findsOneWidget);
      await tester.tap(find.text('Changer les draps'));
      await tester.pumpAndSettle();
      final patch = callsOf(app, 'PATCH').single;
      expect(
        patch.path,
        startsWith('$housekeeping/tasks/$inProgressTaskId/items/'),
      );
      expect(patch.body, {'done': true});
      expect(find.text('Checklist (2/3)'), findsOneWidget);
    });

    testWidgets('tâche non démarrée : la checklist ne se coche pas', (
      tester,
    ) async {
      final (app, _) = await _open(tester, pendingTaskId);
      await tester.tap(find.text('Aérer la chambre'));
      await tester.pumpAndSettle();
      expect(callsOf(app, 'PATCH'), isEmpty);
    });

    testWidgets('refus du serveur : message en rouge', (tester) async {
      final server = HousekeepingApi()
        ..script['PATCH /housekeeping/tasks/$inProgressTaskId/items/$firstItemId'] =
            [
              apiProblem(
                'agency/housekeeping/problem_checklist_locked',
                status: 422,
              ),
            ];
      await _open(tester, inProgressTaskId, server: server);
      await tester.tap(find.text('Aérer la chambre'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'La checklist ne se coche que pendant que la tâche est en cours.',
        ),
        findsOneWidget,
      );
      expect(find.text('Checklist (1/3)'), findsOneWidget);
    });
  });

  group('erreurs', () {
    testWidgets('tâche introuvable : message du serveur et Réessayer', (
      tester,
    ) async {
      final server = HousekeepingApi()
        ..script['GET /housekeeping/tasks/$pendingTaskId'] = [
          apiProblem('agency/housekeeping/problem_task_not_found', status: 404),
        ];
      await _open(tester, pendingTaskId, server: server);
      expect(find.text('Chargement impossible'), findsOneWidget);
      expect(
        find.text(
          'Cette tâche de ménage n\'existe pas dans votre organisation.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('HK-3FA201'), findsOneWidget);
    });

    testWidgets('panne réseau : Réessayer recharge la fiche', (tester) async {
      final server = HousekeepingApi()
        ..script['GET /housekeeping/tasks/$pendingTaskId'] = [networkFailure()];
      await _open(tester, pendingTaskId, server: server);
      expect(find.text('Chargement impossible'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('Démarrer la tâche'), findsOneWidget);
    });
  });

  for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (320.0, 2.0)]) {
    for (final id in [pendingTaskId, completedTaskId]) {
      testWidgets(
        '${width.toInt()} px, texte ×$scale, $id : aucun débordement',
        (tester) async {
          await _open(tester, id, size: Size(width, 2600), textScale: scale);
          expect(find.text('Informations'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
