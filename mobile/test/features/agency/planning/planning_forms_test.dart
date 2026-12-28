import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/forms/select_field.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/harness.dart';
import 'planning_api.dart';
import 'planning_fixtures.dart';
import 'planning_harness.dart';

Future<(Harness, PlanningApi)> openForm(
  WidgetTester tester,
  String listRoute,
  String tooltip, {
  PlanningApi? server,
  Size size = const Size(390, 1600),
  double textScale = 1,
}) async {
  final opened = await openPlanning(
    tester,
    listRoute,
    server: server,
    size: size,
    textScale: textScale,
  );
  await tester.tap(find.byTooltip(tooltip));
  await tester.pumpAndSettle();
  return opened;
}

Future<(Harness, PlanningApi)> openTaskForm(
  WidgetTester tester, {
  PlanningApi? server,
  Size size = const Size(390, 1600),
  double textScale = 1,
}) => openForm(
  tester,
  RouteName.agencyTasks,
  'Nouvelle tâche',
  server: server,
  size: size,
  textScale: textScale,
);

Future<(Harness, PlanningApi)> openEventForm(
  WidgetTester tester, {
  Size size = const Size(390, 1600),
  double textScale = 1,
}) => openForm(
  tester,
  RouteName.agencyPlanningHome,
  'Nouvel événement',
  size: size,
  textScale: textScale,
);

Future<void> _pickSelect(
  WidgetTester tester,
  String label,
  String option,
) async {
  final field = find.byWidgetPredicate(
    (w) => w is SelectField && w.label == label,
  );
  await tester.ensureVisible(field);
  await tester.tap(field);
  await tester.pumpAndSettle();
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}

void main() {
  group('formulaire de tâche', () {
    testWidgets('titre obligatoire : aucune requête envoyée', (tester) async {
      final (app, _) = await openTaskForm(tester);
      expect(find.text('Nouvelle tâche'), findsOneWidget);
      expect(find.text('Ex. Relever les compteurs d’eau'), findsOneWidget);
      await tapText(tester, 'Créer la tâche');
      expect(find.text('Le titre est obligatoire.'), findsOneWidget);
      expect(callsOf(app, 'POST'), isEmpty);
    });

    testWidgets('création : corps complet avec responsable par défaut', (
      tester,
    ) async {
      final (app, _) = await openTaskForm(tester);
      await tester.enterText(
        find.byType(EditableText).first,
        'Relever les compteurs',
      );
      await tester.pumpAndSettle();
      await pickDay(tester, 'Échéance', DateTime(2026, 12, 22));
      await tester.pumpAndSettle();
      await tapText(tester, 'Créer la tâche');
      final post = callsOf(app, 'POST').single;
      expect(post.path, '$planning/tasks');
      final body = post.body! as Map<String, Object?>;
      expect(body['title'], 'Relever les compteurs');
      expect(body['priority'], 'normal');
      expect(body['due_on'], '2026-12-22');
      expect(body['assignee_user_id'], selfUserId);
      expect(body['client_id'], isNotEmpty);
    });

    testWidgets('refus de validation du serveur : message affiché', (
      tester,
    ) async {
      final server = PlanningApi()
        ..script['POST /planning/tasks'] = [
          apiProblem('agency/planning/problem_task_validation', status: 422),
        ];
      final (app, _) = await openTaskForm(tester, server: server);
      await tester.enterText(find.byType(EditableText).first, 'Doublon');
      await pickDay(tester, 'Échéance', DateTime(2026, 12, 22));
      await tester.pumpAndSettle();
      await tapText(tester, 'Créer la tâche');
      expect(
        find.text('Le format du champ title est invalide.'),
        findsOneWidget,
      );
      expect(callsOf(app, 'POST'), hasLength(1));
    });

    testWidgets('320 px à échelle 2 : aucun débordement', (tester) async {
      final server = PlanningApi()
        ..script['GET /planning/tasks?with_cancelled=1'] = [
          {
            'data': <Object?>[],
            'meta': {'has_more': false, 'next_cursor': null},
          },
        ];
      await openTaskForm(
        tester,
        server: server,
        size: const Size(320, 900),
        textScale: 2,
      );
      expect(find.text('Nouvelle tâche'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('formulaire d’événement', () {
    testWidgets('création récurrente avec rappel : corps envoyé', (
      tester,
    ) async {
      final (app, _) = await openEventForm(tester);
      expect(find.text('Nouvel événement'), findsOneWidget);
      expect(find.text('Ex. Visite de contrôle'), findsOneWidget);
      await tester.enterText(find.byType(EditableText).first, 'Point hebdo');
      await tester.pumpAndSettle();
      await _pickSelect(tester, 'Récurrence', 'Chaque semaine');
      expect(find.text('Jusqu’au (facultatif)'), findsOneWidget);
      await _pickSelect(tester, 'Rappel', '1 heure avant');
      await tapText(tester, 'Créer l’événement');
      final post = callsOf(app, 'POST').single;
      expect(post.path, '$planning/events');
      final body = post.body! as Map<String, Object?>;
      expect(body['title'], 'Point hebdo');
      expect(body['kind'], 'appointment');
      expect(body['recurrence'], 'weekly');
      expect(body['recurrence_until'], isNull);
      expect(body['start_time'], '09:00');
      expect(body['reminder_offset_minutes'], 60);
      expect(body['attendees'], isEmpty);
    });

    testWidgets('toute la journée : aucune heure envoyée', (tester) async {
      final (app, _) = await openEventForm(tester);
      await tester.enterText(find.byType(EditableText).first, 'Échéance bail');
      await tester.pumpAndSettle();
      await tapText(tester, 'Toute la journée');
      await _pickSelect(tester, 'Type', 'Échéance');
      await tapText(tester, 'Créer l’événement');
      final body = callsOf(app, 'POST').single.body! as Map<String, Object?>;
      expect(body['start_time'], isNull);
      expect(body['kind'], 'deadline');
    });

    testWidgets('participant membre ajouté puis retiré', (tester) async {
      final (app, _) = await openEventForm(tester);
      expect(find.text('Aucun participant.'), findsOneWidget);
      await tapText(tester, 'Ajouter un membre');
      await tester.tap(find.text('Esther Sossoukpé').last);
      await tester.pumpAndSettle();
      expect(find.text('Aucun participant.'), findsNothing);
      await tester.tap(find.byTooltip('Retirer Esther Sossoukpé'));
      await tester.pumpAndSettle();
      expect(find.text('Aucun participant.'), findsOneWidget);
      expect(callsOf(app, 'POST'), isEmpty);
    });

    testWidgets('modification d’une série : avertissement et PATCH', (
      tester,
    ) async {
      final (app, _) = await openPlanning(
        tester,
        RouteName.agencyPlanningEvent,
        arguments: const ResourceArgs(eventId),
      );
      await tester.tap(find.byTooltip('Modifier l’événement'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Cet événement se répète : la modification s’applique à toute la série.',
        ),
        findsOneWidget,
      );
      await tapText(tester, 'Enregistrer');
      final patch = callsOf(app, 'PATCH').single;
      expect(patch.path, '$planning/events/$eventId');
      expect((patch.body! as Map<String, Object?>)['lock_version'], 1);
    });

    testWidgets('320 px à échelle 2 : aucun débordement', (tester) async {
      await openEventForm(tester, size: const Size(320, 900), textScale: 2);
      expect(tester.takeException(), isNull);
    });
  });

  group('fiches', () {
    testWidgets('événement : annulation confirmée', (tester) async {
      final (app, _) = await openPlanning(
        tester,
        RouteName.agencyPlanningEvent,
        arguments: const ResourceArgs(eventId),
      );
      expect(find.text('[TEST] Rendez-vous mobile'), findsOneWidget);
      await tapText(tester, 'Annuler l’événement');
      await tester.tap(find.text('Annuler l’événement').last);
      await tester.pumpAndSettle();
      expect(
        callsOf(app, 'POST').single.path,
        '$planning/events/$eventId/cancel',
      );
    });

    testWidgets('tâche terminée : Rouvrir la tâche envoie reopen', (
      tester,
    ) async {
      final server = PlanningApi()
        ..script['GET /planning/tasks/$taskId'] = [
          apiFixture('agency/planning/task_done'),
        ];
      final (app, _) = await openPlanning(
        tester,
        RouteName.agencyTask,
        arguments: const ResourceArgs(taskId),
        server: server,
      );
      expect(find.text('Marquer terminée'), findsNothing);
      await tapText(tester, 'Rouvrir la tâche');
      await tester.tap(find.text('Oui, continuer'));
      await tester.pumpAndSettle();
      expect(
        callsOf(app, 'POST').single.path,
        '$planning/tasks/$taskId/reopen',
      );
    });
  });
}
