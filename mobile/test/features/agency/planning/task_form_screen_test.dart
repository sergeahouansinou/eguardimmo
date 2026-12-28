import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/planning/models/planning_task.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'planning_api.dart';
import 'planning_fixtures.dart';
import 'planning_harness.dart';

Future<(Harness, PlanningApi)> _openForm(
  WidgetTester tester, {
  PlanningApi? server,
  Size size = const Size(390, 2000),
  double textScale = 1,
  Object? arguments,
}) async {
  if (arguments != null) {
    return openPlanning(
      tester,
      RouteName.agencyTaskForm,
      arguments: arguments,
      server: server,
      size: size,
      textScale: textScale,
    );
  }
  final opened = await openPlanning(
    tester,
    RouteName.agencyTasks,
    server: server,
    size: size,
    textScale: textScale,
  );
  await tester.tap(find.byTooltip('Nouvelle tâche'));
  await tester.pumpAndSettle();
  return opened;
}

PlanningTask _task(String name) => PlanningTask.fromJson(
  apiObject('agency/planning/$name')['data']! as Map<String, Object?>,
);

Finder get _titleField => find.byType(EditableText).at(0);
Finder get _remindField => find.byType(EditableText).at(1);

Map<String, Object?> _body(Harness app) =>
    callsOf(app, 'POST').single.body! as Map<String, Object?>;

void main() {
  testWidgets('formulaire vide : sections, placeholders et compteur requis', (
    tester,
  ) async {
    await _openForm(tester);
    for (final text in [
      'Informations',
      'Planification',
      'Responsable et rattachement',
      'Responsable',
      'Bien',
      'Ex. Relever les compteurs d’eau',
      'Choisir',
      '0 / 120',
      'Créer la tâche',
      'champ requis',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.text('Moi (Agence Test)'), findsOneWidget);
    await openChoice(tester, 'Responsable');
    expect(find.text('Esther Sossoukpé'), findsOneWidget);
    expect(find.text('Samson Kadja'), findsNothing);
  });

  testWidgets('bien : liste avec recherche', (tester) async {
    await _openForm(tester);
    await openChoice(tester, 'Bien');
    expect(find.text('Résidence Roy'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('Résidence Roy'), findsNothing);
  });

  testWidgets('échéance absente : refus local, aucune requête', (tester) async {
    final (app, _) = await _openForm(tester);
    await tester.enterText(_titleField, 'Relever les compteurs');
    await tester.pumpAndSettle();
    await tapText(tester, 'Créer la tâche');
    expect(find.text('Choisissez une échéance.'), findsOneWidget);
    expect(callsOf(app, 'POST'), isEmpty);
  });

  testWidgets('caractères interdits et rappel hors bornes : erreurs locales', (
    tester,
  ) async {
    final (app, _) = await _openForm(tester);
    await tester.enterText(_titleField, 'Titre <script>');
    await pickDay(tester, 'Échéance', DateTime(2026, 12, 22));
    await tester.enterText(_remindField, '95');
    await tester.pumpAndSettle();
    await tapText(tester, 'Créer la tâche');
    expect(find.text('Les caractères < et > sont interdits.'), findsOneWidget);
    expect(
      find.text('Le rappel est un nombre entier de jours entre 0 et 90.'),
      findsOneWidget,
    );
    expect(callsOf(app, 'POST'), isEmpty);
  });

  testWidgets('échéance choisie aux roulettes : affichée JJ/MM/AAAA', (
    tester,
  ) async {
    await _openForm(tester);
    await pickDay(tester, 'Échéance', DateTime(2026, 12, 22));
    expect(find.text('22/12/2026'), findsOneWidget);
  });

  testWidgets('création : responsable, bien, rappel et échéance envoyés', (
    tester,
  ) async {
    final (app, _) = await _openForm(tester);
    await tester.enterText(_titleField, 'Relever les compteurs');
    await pickDay(tester, 'Échéance', DateTime(2026, 12, 24));
    await tester.enterText(_remindField, '3');
    await tester.pumpAndSettle();
    await pickChoice(tester, 'Responsable', 'Esther Sossoukpé');
    await pickChoice(tester, 'Bien', 'Résidence Roy');
    await tapText(tester, 'Créer la tâche');
    final body = _body(app);
    expect(callsOf(app, 'POST').single.path, '$planning/tasks');
    expect(body['title'], 'Relever les compteurs');
    expect(body['due_on'], '2026-12-24');
    expect(body['remind_days_before'], 3);
    expect(body['assignee_user_id'], colleagueUserId);
    expect(body['property_id'], '01a1ef81-4fa7-73e7-83f2-ee41e69f4bee');
    expect(body['priority'], 'normal');
    expect(body['client_id'], isNotEmpty);
    expect(app.router.current.name, isNot(RouteName.agencyTaskForm));
    expect(find.text('Tâche créée avec succès'), findsOneWidget);
  });

  testWidgets('« Non assignée » : aucun responsable envoyé', (tester) async {
    final (app, _) = await _openForm(tester);
    await tester.enterText(_titleField, 'Tâche libre');
    await pickDay(tester, 'Échéance', DateTime(2026, 12, 24));
    await pickChoice(tester, 'Responsable', 'Non assignée');
    await tapText(tester, 'Créer la tâche');
    expect(_body(app)['assignee_user_id'], isNull);
    expect(_body(app)['property_id'], isNull);
  });

  testWidgets('« Demain » : échéance et rappel posés, puis annulés', (
    tester,
  ) async {
    await _openForm(tester);
    await tapText(tester, 'Demain');
    expect(find.text('22/12/2026'), findsOneWidget);
    expect(tester.widget<EditableText>(_remindField).controller.text, '1');
    expect(find.text('Échéance demain, rappel la veille.'), findsOneWidget);
    await tapText(tester, 'Annuler');
    expect(find.text('22/12/2026'), findsNothing);
    expect(tester.widget<EditableText>(_remindField).controller.text, isEmpty);
    expect(find.text('Échéance demain, rappel la veille.'), findsNothing);
  });

  testWidgets('« Modèle » : titre, échéance à 5 jours et rappel', (
    tester,
  ) async {
    final (app, _) = await _openForm(tester);
    await tapText(tester, 'Modèle');
    expect(find.text('Relever les compteurs d’eau'), findsOneWidget);
    await tapText(tester, 'Créer la tâche');
    final body = _body(app);
    expect(body['title'], 'Relever les compteurs d’eau');
    expect(body['due_on'], '2026-12-26');
    expect(body['remind_days_before'], 2);
  });

  testWidgets('dictée : titre, échéance et responsable lus dans la phrase', (
    tester,
  ) async {
    final (app, _) = await _openForm(tester);
    await tapText(tester, 'Dicter');
    expect(find.text('Dicter une tâche'), findsOneWidget);
    await tester.enterText(
      find.byType(EditableText).last,
      'relever les compteurs demain pour Esther',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Appliquer'));
    await tester.pumpAndSettle();
    expect(find.text('Titre et échéance compris.'), findsOneWidget);
    await tapText(tester, 'Créer la tâche');
    final body = _body(app);
    expect(body['title'], 'Relever les compteurs');
    expect(body['due_on'], '2026-12-22');
    expect(body['assignee_user_id'], colleagueUserId);
  });

  testWidgets('dictée : Appliquer reste inactif tant que la phrase est vide', (
    tester,
  ) async {
    await _openForm(tester);
    await tapText(tester, 'Dicter');
    await tester.tap(find.text('Appliquer'));
    await tester.pumpAndSettle();
    expect(find.text('Dicter une tâche'), findsOneWidget);
    await tester.tap(find.text('Annuler').last);
    await tester.pumpAndSettle();
    expect(find.text('Dicter une tâche'), findsNothing);
  });

  testWidgets('modification : champs préremplis puis PATCH avec lock_version', (
    tester,
  ) async {
    final (app, _) = await _openForm(
      tester,
      arguments: ItemArgs<PlanningTask>(_task('task')),
    );
    expect(find.text('Modifier la tâche'), findsOneWidget);
    expect(find.text('[TEST] Tache mobile'), findsOneWidget);
    expect(find.text('22/12/2026'), findsOneWidget);
    expect(find.text('Dicter'), findsNothing);
    await tester.enterText(_titleField, 'Titre modifié');
    await tester.pumpAndSettle();
    await tapText(tester, 'Enregistrer');
    final patch = callsOf(app, 'PATCH').single;
    expect(patch.path, '$planning/tasks/$taskId');
    final body = patch.body! as Map<String, Object?>;
    expect(body['lock_version'], 1);
    expect(body['title'], 'Titre modifié');
    expect(body['priority'], 'urgent');
    expect(body['unit_id'], '01a24d16-88eb-73a3-a01e-8c727acc2c23');
    expect(body.containsKey('client_id'), isFalse);
    expect(find.text('Tâche enregistrée avec succès'), findsOneWidget);
  });

  testWidgets('modification refusée (409) : message du serveur dans le champ', (
    tester,
  ) async {
    final server = PlanningApi()
      ..script['PATCH /planning/tasks/$taskId'] = [
        problem(
          409,
          'planning_version_conflict',
          'L’élément a été modifié depuis sa lecture : rechargez-le.',
        ),
      ];
    final (app, _) = await _openForm(
      tester,
      server: server,
      arguments: ItemArgs<PlanningTask>(_task('task')),
    );
    await tapText(tester, 'Enregistrer');
    expect(
      find.text('L’élément a été modifié depuis sa lecture : rechargez-le.'),
      findsOneWidget,
    );
    expect(app.router.current.name, RouteName.agencyTaskForm);
  });

  testWidgets('choix illisibles : Chargement impossible puis Réessayer', (
    tester,
  ) async {
    final server = PlanningApi()..script['GET /members'] = [networkFailure()];
    await _openForm(tester, server: server);
    expect(find.text('Chargement impossible'), findsOneWidget);
    expect(find.text('Créer la tâche'), findsNothing);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Créer la tâche'), findsOneWidget);
  });

  for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (320.0, 2.0)]) {
    testWidgets('${width.toInt()} px, texte ×$scale : aucun débordement', (
      tester,
    ) async {
      await _openForm(tester, size: Size(width, 2600), textScale: scale);
      await tester.enterText(
        _titleField,
        'Relever les compteurs d’eau du site',
      );
      await tester.pumpAndSettle();
      await tapText(tester, 'Créer la tâche');
      expect(find.text('Informations'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
