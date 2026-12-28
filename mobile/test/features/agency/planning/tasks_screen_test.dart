import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/shared/planche/planche.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'planning_api.dart';
import 'planning_fixtures.dart';
import 'planning_harness.dart';

const _title = '[TEST] Tache mobile';
const _overdueTitle = '[TEST] Tache sans responsable';
const _doneTitle = '[TEST] Tache a terminer';
const _cancelledTitle = '[TEST] Tache a annuler';

Map<String, Object?> _emptyPage() => {
  'data': <Object?>[],
  'meta': {
    'has_more': false,
    'next_cursor': null,
    'tabs': {'mine': 0, 'team': 0, 'overdue': 0, 'done': 0, 'open': 0},
  },
};

int _listReads(Harness app) => app.api.calls
    .where((c) => c.path.endsWith('/tasks') && c.query?['due_from'] == null)
    .length;

Future<void> _pickFilter(WidgetTester tester, String label) async {
  await tester.tap(find.byTooltip('Filtrer par statut'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

Future<void> _startSelecting(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel('Sélectionner plusieurs tâches'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('liste chargée : les quatre tâches, retard et responsable', (
    tester,
  ) async {
    final (app, _) = await openPlanning(tester, RouteName.agencyTasks);
    expect(find.text('Tâches'), findsWidgets);
    for (final title in [_title, _overdueTitle, _doneTitle, _cancelledTitle]) {
      expect(find.text(title), findsOneWidget);
    }
    expect(find.text('En retard de 20 j'), findsOneWidget);
    expect(find.text('Non assignée'), findsWidgets);
    expect(find.text('Résidence Le Roux · LOT-49335'), findsOneWidget);
    expect(_listReads(app), 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('les tâches ouvertes viennent avant les terminées', (
    tester,
  ) async {
    await openPlanning(tester, RouteName.agencyTasks);
    double top(String title) => tester.getTopLeft(find.text(title)).dy;
    expect(top(_overdueTitle), lessThan(top(_title)));
    expect(top(_title), lessThan(top(_doneTitle)));
    expect(top(_doneTitle), lessThan(top(_cancelledTitle)));
  });

  testWidgets('filtre Terminées : relit avec status=done', (tester) async {
    final (app, _) = await openPlanning(tester, RouteName.agencyTasks);
    await _pickFilter(tester, 'Terminées');
    expect(app.api.calls.last.query!['status'], 'done');
    expect(find.text(_doneTitle), findsOneWidget);
    expect(find.text(_title), findsNothing);
  });

  testWidgets('filtre En retard : relit avec overdue=1', (tester) async {
    final (app, _) = await openPlanning(tester, RouteName.agencyTasks);
    await _pickFilter(tester, 'En retard');
    expect(app.api.calls.last.query!['overdue'], 1);
    expect(find.text(_overdueTitle), findsOneWidget);
    expect(find.text(_title), findsNothing);
  });

  testWidgets('« Mes tâches » : relit avec assignee=me', (tester) async {
    final (app, _) = await openPlanning(tester, RouteName.agencyTasks);
    await tester.tap(find.byWidgetPredicate((w) => w is PlancheStatusFilter));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mes tâches').last);
    await tester.pumpAndSettle();
    expect(app.api.calls.last.query!['assignee'], 'me');
    expect(find.text(_overdueTitle), findsNothing);
    expect(find.text(_title), findsOneWidget);
  });

  testWidgets('recherche : terme envoyé après la temporisation', (
    tester,
  ) async {
    final (app, _) = await openPlanning(tester, RouteName.agencyTasks);
    await tester.enterText(find.byType(EditableText).first, 'responsable');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(app.api.calls.last.query!['q'], 'responsable');
    expect(find.text(_overdueTitle), findsOneWidget);
    expect(find.text(_title), findsNothing);
  });

  testWidgets('case rapide : termine la tâche sans ouvrir la fiche', (
    tester,
  ) async {
    final (app, _) = await openPlanning(tester, RouteName.agencyTasks);
    await tester.tap(find.byTooltip('Marquer $_title comme terminée'));
    await tester.pumpAndSettle();
    final post = callsOf(app, 'POST').single;
    expect(post.path, '$planning/tasks/$taskId/complete');
    expect(find.text('Tâche marquée comme terminée'), findsOneWidget);
    expect(app.router.current.name, RouteName.agencyTasks);
  });

  testWidgets('tâche déjà clôturée ailleurs : le refus du serveur est lu', (
    tester,
  ) async {
    final server = PlanningApi()
      ..script['POST /planning/tasks/$taskId/complete'] = [
        problem(
          409,
          'planning_task_not_open',
          'Cette tâche est déjà terminée ou annulée : rouvrez-la d’abord.',
        ),
      ];
    await openPlanning(tester, RouteName.agencyTasks, server: server);
    await tester.tap(find.byTooltip('Marquer $_title comme terminée'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Cette tâche est déjà terminée ou annulée : rouvrez-la d’abord.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('sélection : terminer en groupe envoie une seule requête', (
    tester,
  ) async {
    final (app, _) = await openPlanning(tester, RouteName.agencyTasks);
    await _startSelecting(tester);
    await tester.tap(find.text(_title));
    await tester.pumpAndSettle();
    expect(find.text('Terminer (1)'), findsOneWidget);
    expect(find.text('Reporter'), findsOneWidget);
    expect(find.text('Assigner'), findsOneWidget);
    await tester.tap(find.text('Terminer (1)'));
    await tester.pumpAndSettle();
    final post = callsOf(app, 'POST').single;
    expect(post.path, '$planning/tasks/bulk/complete');
    expect(post.body, {
      'ids': [taskId],
    });
    expect(find.text('Terminer (1)'), findsNothing);
    expect(find.text('1 tâche(s) terminée(s)'), findsOneWidget);
  });

  testWidgets('sélection : reporter envoie la nouvelle échéance', (
    tester,
  ) async {
    final (app, _) = await openPlanning(tester, RouteName.agencyTasks);
    await _startSelecting(tester);
    await tester.tap(find.text(_title));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reporter'));
    await tester.pumpAndSettle();
    expect(find.text('Reporter 1 tâche(s)'), findsOneWidget);
    await tester.tap(find.text('Reporter').last);
    await tester.pumpAndSettle();
    expect(find.text('Date requise'), findsOneWidget);
    expect(callsOf(app, 'POST'), isEmpty);
    await pickDay(tester, 'Nouvelle échéance', DateTime(2027, 1, 5));
    await tester.tap(find.text('Reporter').last);
    await tester.pumpAndSettle();
    final post = callsOf(app, 'POST').single;
    expect(post.path, '$planning/tasks/bulk/postpone');
    expect(post.body, {
      'ids': [taskId],
      'due_on': '2027-01-05',
    });
  });

  testWidgets('sélection : assigner à un membre actif', (tester) async {
    final (app, _) = await openPlanning(tester, RouteName.agencyTasks);
    await _startSelecting(tester);
    await tester.tap(find.text(_title));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Assigner'));
    await tester.pumpAndSettle();
    expect(find.text('Assigner 1 tâche(s) à'), findsOneWidget);
    expect(find.text('Samson Kadja'), findsNothing);
    await tester.tap(find.text('Esther Sossoukpé'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Assigner').last);
    await tester.pumpAndSettle();
    final post = callsOf(app, 'POST').single;
    expect(post.path, '$planning/tasks/bulk/assign');
    expect(post.body, {
      'ids': [taskId],
      'assignee_user_id': colleagueUserId,
    });
  });

  testWidgets('action groupée refusée : le message du serveur est affiché', (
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
    await _startSelecting(tester);
    await tester.tap(find.text(_title));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terminer (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Cette tâche n’est plus ouverte.'), findsOneWidget);
  });

  testWidgets('toucher une tâche ouvre sa fiche avec son identifiant', (
    tester,
  ) async {
    final (app, _) = await openPlanning(tester, RouteName.agencyTasks);
    await tester.tap(find.text(_title));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.agencyTask);
    expect((app.router.current.arguments! as ResourceArgs).id, taskId);
    expect(find.text('Marquer terminée'), findsOneWidget);
  });

  testWidgets('« Nouvelle tâche » ouvre le formulaire', (tester) async {
    final (app, _) = await openPlanning(tester, RouteName.agencyTasks);
    await tester.tap(find.byTooltip('Nouvelle tâche'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.agencyTaskForm);
  });

  testWidgets('comptable : ni création, ni sélection, ni case rapide', (
    tester,
  ) async {
    final server = PlanningApi()..roles = 'agency/roles_accountant';
    await openPlanning(tester, RouteName.agencyTasks, server: server);
    expect(find.text(_title), findsOneWidget);
    expect(find.byTooltip('Nouvelle tâche'), findsNothing);
    expect(
      find.bySemanticsLabel('Sélectionner plusieurs tâches'),
      findsNothing,
    );
    expect(find.byTooltip('Marquer $_title comme terminée'), findsNothing);
  });

  testWidgets('liste vide : message centré, sans cadre', (tester) async {
    final server = PlanningApi()
      ..script['GET /planning/tasks?with_cancelled=1'] = [_emptyPage()];
    await openPlanning(tester, RouteName.agencyTasks, server: server);
    expect(find.text('Aucune tâche trouvée'), findsOneWidget);
    expect(
      find.text('Modifiez votre recherche ou vos filtres.'),
      findsOneWidget,
    );
    expect(find.byType(PlancheEmpty), findsOneWidget);
    expect(
      find.ancestor(
        of: find.byType(PlancheEmpty),
        matching: find.byType(PlancheCard),
      ),
      findsNothing,
    );
    expect(find.byType(PlancheRegister), findsNothing);
  });

  testWidgets('panne réseau : message et Réessayer relit la liste', (
    tester,
  ) async {
    final server = PlanningApi()
      ..script['GET /planning/tasks?with_cancelled=1'] = [networkFailure()];
    final (app, _) = await openPlanning(
      tester,
      RouteName.agencyTasks,
      server: server,
    );
    expect(find.text('Chargement impossible'), findsOneWidget);
    expect(find.text(_title), findsNothing);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text(_title), findsOneWidget);
    expect(find.text('Chargement impossible'), findsNothing);
    expect(_listReads(app), 2);
  });

  for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (320.0, 2.0)]) {
    testWidgets('${width.toInt()} px, texte ×$scale : aucun débordement', (
      tester,
    ) async {
      await openPlanning(
        tester,
        RouteName.agencyTasks,
        size: Size(width, 2400),
        textScale: scale,
      );
      expect(find.text(_title), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    '320 px, texte ×2 : sélection et barre d’actions sans débordement',
    (tester) async {
      await openPlanning(
        tester,
        RouteName.agencyTasks,
        size: const Size(320, 2400),
        textScale: 2,
      );
      await _startSelecting(tester);
      await tester.tap(find.text(_title));
      await tester.pumpAndSettle();
      expect(find.text('Terminer (1)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
