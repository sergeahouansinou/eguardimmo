import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/planning/models/planning_task.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'planning_api.dart';
import 'planning_fixtures.dart';
import 'planning_harness.dart';

Future<void> _openTask(
  WidgetTester tester,
  String id, {
  PlanningApi? server,
  Size size = const Size(390, 1600),
  double textScale = 1,
}) async {
  await openPlanning(
    tester,
    RouteName.agencyTask,
    arguments: ResourceArgs(id),
    server: server,
    size: size,
    textScale: textScale,
  );
}

Future<void> _confirm(WidgetTester tester, String action) async {
  await tapText(tester, action);
  await tester.tap(find.text('Oui, continuer'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('tâche ouverte : toutes les zones de la fiche', (tester) async {
    await openPlanning(
      tester,
      RouteName.agencyTask,
      arguments: const ResourceArgs(taskId),
    );
    expect(find.text('[TEST] Tache mobile'), findsOneWidget);
    expect(find.text('Ouverte'), findsOneWidget);
    expect(find.text('Demain'), findsOneWidget);
    expect(find.text('22 déc. 2026'), findsOneWidget);
    expect(find.text('2 jours avant'), findsOneWidget);
    expect(find.text('Agence Test'), findsWidgets);
    expect(find.text('Résidence Le Roux · LOT-49335'), findsOneWidget);
    expect(find.text('Collaborateur · propriétaire'), findsOneWidget);
    expect(find.text('Marquer terminée'), findsOneWidget);
    expect(find.text('Annuler la tâche'), findsOneWidget);
    expect(find.text('Clôture'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tâche en retard et sans responsable', (tester) async {
    await _openTask(tester, overdueTaskId);
    expect(find.text('En retard de 20 j'), findsOneWidget);
    expect(find.text('Non assignée'), findsOneWidget);
    expect(find.text('Aucun'), findsOneWidget);
    expect(find.text('Rattachement'), findsNothing);
  });

  testWidgets('tâche terminée : clôture lue, seule la réouverture reste', (
    tester,
  ) async {
    await _openTask(tester, doneTaskId);
    expect(find.text('Clôture'), findsOneWidget);
    expect(find.text('Terminée par'), findsOneWidget);
    expect(find.text('Marquer terminée'), findsNothing);
    expect(find.text('Rouvrir la tâche'), findsOneWidget);
    expect(find.byTooltip('Modifier la tâche'), findsNothing);
  });

  testWidgets('terminer : confirmation, POST puis fiche relue', (tester) async {
    final (app, _) = await openPlanning(
      tester,
      RouteName.agencyTask,
      arguments: const ResourceArgs(taskId),
    );
    await tapText(tester, 'Marquer terminée');
    expect(find.text('Marquer cette tâche comme terminée ?'), findsOneWidget);
    expect(callsOf(app, 'POST'), isEmpty);
    await tester.tap(find.text('Oui, continuer'));
    await tester.pumpAndSettle();
    expect(
      callsOf(app, 'POST').single.path,
      '$planning/tasks/$taskId/complete',
    );
    expect(app.api.calls.last.path, '$planning/tasks/$taskId');
    expect(find.text('Tâche marquée comme terminée'), findsOneWidget);
  });

  testWidgets('refuser la confirmation : aucune écriture', (tester) async {
    final (app, _) = await openPlanning(
      tester,
      RouteName.agencyTask,
      arguments: const ResourceArgs(taskId),
    );
    await tapText(tester, 'Marquer terminée');
    await tester.tap(find.text('Annuler').last);
    await tester.pumpAndSettle();
    expect(callsOf(app, 'POST'), isEmpty);
  });

  testWidgets('annuler la tâche : POST cancel', (tester) async {
    final (app, _) = await openPlanning(
      tester,
      RouteName.agencyTask,
      arguments: const ResourceArgs(taskId),
    );
    await _confirm(tester, 'Annuler la tâche');
    expect(callsOf(app, 'POST').single.path, '$planning/tasks/$taskId/cancel');
    expect(find.text('Tâche annulée'), findsWidgets);
  });

  testWidgets('tâche annulée : Rouvrir la tâche envoie reopen', (tester) async {
    final (app, _) = await openPlanning(
      tester,
      RouteName.agencyTask,
      arguments: const ResourceArgs(cancelledTaskId),
    );
    await _confirm(tester, 'Rouvrir la tâche');
    expect(
      callsOf(app, 'POST').single.path,
      '$planning/tasks/$cancelledTaskId/reopen',
    );
  });

  testWidgets('refus du serveur : message en rouge, fiche relue', (
    tester,
  ) async {
    final server = PlanningApi()
      ..script['POST /planning/tasks/$taskId/complete'] = [
        apiProblem('agency/planning/problem_task_not_open', status: 409),
      ];
    await openPlanning(
      tester,
      RouteName.agencyTask,
      arguments: const ResourceArgs(taskId),
      server: server,
    );
    await _confirm(tester, 'Marquer terminée');
    expect(
      find.text(
        'Cette tâche est déjà terminée ou annulée : rouvrez-la d\'abord.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('crayon : ouvre le formulaire avec la tâche', (tester) async {
    final (app, _) = await openPlanning(
      tester,
      RouteName.agencyTask,
      arguments: const ResourceArgs(taskId),
    );
    await tester.tap(find.byTooltip('Modifier la tâche'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.agencyTaskForm);
    expect(
      (app.router.current.arguments! as ItemArgs<PlanningTask>).item.id,
      taskId,
    );
  });

  testWidgets('comptable : lecture seule, ni crayon ni actions', (
    tester,
  ) async {
    final server = PlanningApi()..roles = 'agency/roles_accountant';
    await openPlanning(
      tester,
      RouteName.agencyTask,
      arguments: const ResourceArgs(taskId),
      server: server,
    );
    expect(find.text('[TEST] Tache mobile'), findsOneWidget);
    expect(find.byTooltip('Modifier la tâche'), findsNothing);
    expect(find.text('Marquer terminée'), findsNothing);
    expect(find.text('Annuler la tâche'), findsNothing);
  });

  testWidgets('tâche introuvable : message du serveur et Réessayer', (
    tester,
  ) async {
    final server = PlanningApi()
      ..script['GET /planning/tasks/$taskId'] = [
        apiProblem('agency/planning/problem_bulk_task_not_found', status: 404),
      ];
    await openPlanning(
      tester,
      RouteName.agencyTask,
      arguments: const ResourceArgs(taskId),
      server: server,
    );
    expect(find.text('Chargement impossible'), findsOneWidget);
    expect(
      find.text('Cette tâche n\'existe pas dans votre organisation.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('[TEST] Tache mobile'), findsOneWidget);
  });

  testWidgets('panne réseau : Réessayer recharge la fiche', (tester) async {
    final server = PlanningApi()
      ..script['GET /planning/tasks/$taskId'] = [networkFailure()];
    await openPlanning(
      tester,
      RouteName.agencyTask,
      arguments: const ResourceArgs(taskId),
      server: server,
    );
    expect(find.text('Chargement impossible'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Marquer terminée'), findsOneWidget);
  });

  for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (320.0, 2.0)]) {
    testWidgets('${width.toInt()} px, texte ×$scale : aucun débordement', (
      tester,
    ) async {
      await _openTask(
        tester,
        taskId,
        size: Size(width, 2600),
        textScale: scale,
      );
      expect(find.text('Marquer terminée'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('320 px, texte ×2 : tâche terminée sans débordement', (
    tester,
  ) async {
    await _openTask(
      tester,
      doneTaskId,
      size: const Size(320, 2600),
      textScale: 2,
    );
    expect(find.text('Clôture'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
