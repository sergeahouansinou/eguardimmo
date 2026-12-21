import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import 'planning_api.dart';
import 'planning_fixtures.dart';
import 'planning_harness.dart';

void main() {
  testWidgets('onglets avec compteurs et tâche affichée', (tester) async {
    await openPlanning(tester, RouteName.agencyTasks);
    expect(find.text('Mes tâches (3)'), findsOneWidget);
    expect(find.text('Terminées (2)'), findsOneWidget);
    expect(find.text('[TEST] Tache mobile'), findsOneWidget);
    expect(find.text('Responsable'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('onglet Terminées : relit avec tab=done', (tester) async {
    final (app, _) = await openPlanning(tester, RouteName.agencyTasks);
    await tapText(tester, 'Terminées (2)');
    expect(app.api.calls.last.query!['tab'], 'done');
    expect(find.text('[TEST] Tache a terminer'), findsOneWidget);
    expect(find.text('[TEST] Tache mobile'), findsNothing);
  });

  testWidgets('case rapide : termine la tâche sans ouvrir la fiche', (
    tester,
  ) async {
    final (app, _) = await openPlanning(tester, RouteName.agencyTasks);
    await tester.tap(
      find.byTooltip('Marquer « [TEST] Tache mobile » comme terminée'),
    );
    await tester.pumpAndSettle();
    final post = callsOf(app, 'POST').single;
    expect(post.path, '$planning/tasks/$taskId/complete');
    expect(find.text('Tâche marquée comme terminée.'), findsOneWidget);
    expect(app.router.current.name, RouteName.agencyTasks);
  });

  testWidgets('appui long : sélection et terminer en groupe', (tester) async {
    final (app, _) = await openPlanning(tester, RouteName.agencyTasks);
    await tester.longPress(find.text('[TEST] Tache mobile'));
    await tester.pumpAndSettle();
    expect(find.text('Terminer (1)'), findsOneWidget);
    expect(find.text('Reporter'), findsOneWidget);
    expect(find.text('Assigner'), findsOneWidget);
    await tapText(tester, 'Terminer (1)');
    await tester.tap(find.text('Terminer').last);
    await tester.pumpAndSettle();
    final post = callsOf(app, 'POST').single;
    expect(post.path, '$planning/tasks/bulk/complete');
    expect(post.body, {
      'ids': [taskId],
    });
    expect(find.text('Terminer (1)'), findsNothing);
  });

  testWidgets('action groupée refusée : l’échec global est affiché', (
    tester,
  ) async {
    final server = PlanningApi()
      ..script['POST /planning/tasks/bulk/complete'] = [
        problem(
          409,
          'planning_task_not_open',
          'Cette tâche n’est plus ouverte.',
        ),
      ];
    await openPlanning(tester, RouteName.agencyTasks, server: server);
    await tester.longPress(find.text('[TEST] Tache mobile'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Terminer (1)');
    await tester.tap(find.text('Terminer').last);
    await tester.pumpAndSettle();
    expect(find.text('Cette tâche n’est plus ouverte.'), findsOneWidget);
  });

  testWidgets('toucher une tâche ouvre sa fiche avec son identifiant', (
    tester,
  ) async {
    final (app, _) = await openPlanning(tester, RouteName.agencyTasks);
    await tapText(tester, '[TEST] Tache mobile');
    expect(app.router.current.name, RouteName.agencyTask);
    expect((app.router.current.arguments! as ResourceArgs).id, taskId);
    expect(find.text('Marquer terminée'), findsOneWidget);
    expect(find.text('Priorité'), findsOneWidget);
  });

  testWidgets('fiche : terminer puis message de confirmation', (tester) async {
    final (app, _) = await openPlanning(
      tester,
      RouteName.agencyTask,
      arguments: const ResourceArgs(taskId),
    );
    await tapText(tester, 'Marquer terminée');
    await tester.tap(find.text('Marquer terminée').last);
    await tester.pumpAndSettle();
    expect(
      callsOf(app, 'POST').single.path,
      '$planning/tasks/$taskId/complete',
    );
  });

  testWidgets('liste vide : message dédié', (tester) async {
    final server = PlanningApi()
      ..script['GET /planning/tasks?tab=mine'] = [
        {
          'data': <Object?>[],
          'meta': {
            'has_more': false,
            'next_cursor': null,
            'tabs': {'mine': 0, 'team': 0, 'overdue': 0, 'done': 0, 'open': 0},
          },
        },
      ];
    await openPlanning(tester, RouteName.agencyTasks, server: server);
    expect(find.text('Aucune tâche dans cet onglet.'), findsOneWidget);
  });

  testWidgets('320 px : aucun débordement', (tester) async {
    await openPlanning(
      tester,
      RouteName.agencyTasks,
      size: const Size(320, 900),
    );
    expect(tester.takeException(), isNull);
  });
}
