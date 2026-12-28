import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/shared/planche/planche.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import '../../../helpers/wheel.dart';
import 'incidents_harness.dart';

Future<(Harness, IncidentsApi)> _open(
  WidgetTester tester, {
  String id = createdIncidentId,
  IncidentsApi? server,
  Size size = const Size(390, 2400),
  double textScale = 1,
}) => openIncidents(
  tester,
  detailRoute,
  arguments: ResourceArgs(id),
  server: server,
  size: size,
  textScale: textScale,
);

Map<String, Object?> _body(Harness app, String method) =>
    callsOf(app, method).single.body! as Map<String, Object?>;

void main() {
  testWidgets('fiche complète : résumé, élément, état et tâches', (
    tester,
  ) async {
    await _open(tester);
    for (final text in [
      'Détail de l’incident',
      "Fuite sous l'évier",
      'Élevé',
      'En attente',
      'Signalé par Awa Diallo',
      'Signalé le 22 nov. 2026',
      'T3 · 12 rue du Port, Marseille',
      'Élément concerné',
      'Cuisine',
      'Plomberie',
      'État :',
      'Endommagé',
      'Joint détérioré',
      'Tâches correctives',
      'Appeler le plombier',
      'Contrôler la réparation',
      'Ouverte',
      'Terminée',
      'Marc Chevalier · 22 nov. 2026',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }
    expect(find.byTooltip('Créer une tâche corrective'), findsOneWidget);
    expect(find.byTooltip('Actions'), findsOneWidget);
  });

  testWidgets('incident résolu : date de résolution, sans tâche', (
    tester,
  ) async {
    await _open(tester, id: resolvedIncidentId);
    expect(find.text('Résolu le 10 nov. 2026'), findsOneWidget);
    expect(find.text('Aucune tâche associée'), findsOneWidget);
  });

  testWidgets('lecture en échec : message puis Réessayer', (tester) async {
    final server = IncidentsApi()
      ..script['GET /incidents/$createdIncidentId'] = [networkFailure()];
    await _open(tester, server: server);
    expect(find.text('Chargement impossible'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Tâches correctives'), findsOneWidget);
  });

  testWidgets('toucher une tâche ouvre sa fiche', (tester) async {
    final (app, _) = await _open(tester);
    await tester.tap(find.text('Appeler le plombier'));
    await tester.pumpAndSettle();
    expect((app.router.current.arguments! as ResourceArgs).id, firstTaskId);
  });

  testWidgets('changer le statut : PATCH avec la version lue, rechargement', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await tester.tap(find.byTooltip('Actions'));
    await tester.pumpAndSettle();
    for (final text in [
      'Changer le statut',
      'Ouvrir une intervention',
      'Créer une tâche corrective',
      'Supprimer l’incident',
      'Fermer',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }
    await tester.tap(find.text('Changer le statut'));
    await tester.pumpAndSettle();
    expect(find.text('Statut de l’incident'), findsOneWidget);
    app.api.calls.clear();
    await tester.tap(find.text('Résolu'));
    await tester.pumpAndSettle();
    final patch = callsOf(app, 'PATCH').single;
    expect(patch.path, '$incidentsPath/$createdIncidentId/status');
    expect(patch.body, {'status': 'resolved', 'lock_version': 1});
    expect(find.text('Incident : Résolu'), findsOneWidget);
    expect(callsOf(app, 'GET'), isNotEmpty);
  });

  testWidgets('statut modifié entre-temps : message du serveur et relecture', (
    tester,
  ) async {
    final server = IncidentsApi()
      ..script['PATCH /incidents/$createdIncidentId/status'] = [
        apiProblem('agency/incidents/problem_version_conflict', status: 409),
      ];
    final (app, _) = await _open(tester, server: server);
    await tester.tap(find.byTooltip('Actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Changer le statut'));
    await tester.pumpAndSettle();
    app.api.calls.clear();
    await tester.tap(find.text('Résolu'));
    await tester.pumpAndSettle();
    expect(find.textContaining('modifié depuis sa lecture'), findsOneWidget);
    expect(callsOf(app, 'GET'), isNotEmpty);
  });

  testWidgets('« + » : tâche corrective liée à l’incident', (tester) async {
    final (app, _) = await _open(tester);
    await tester.tap(find.byTooltip('Créer une tâche corrective'));
    await tester.pumpAndSettle();
    expect(find.text('Créer une tâche corrective'), findsWidgets);
    await tester.enterText(find.byType(EditableText).first, 'Changer le joint');
    await tester.pumpAndSettle();
    await tester.tap(
      find.byWidgetPredicate(
        (w) => w is PlancheSelectField && w.semanticLabel == 'Échéance',
      ),
    );
    await tester.pumpAndSettle();
    await pickOnWheel(tester, DateTime(2027, 1, 5));
    app.api.calls.clear();
    await tester.tap(find.text('Créer'));
    await tester.pumpAndSettle();
    final post = callsOf(app, 'POST').single;
    expect(post.path, '$incidentsPath/$createdIncidentId/tasks');
    final body = _body(app, 'POST');
    expect(body['title'], 'Changer le joint');
    expect(body['due_on'], '2027-01-05');
    expect(body['client_id'], isNotEmpty);
    expect(body.containsKey('assignee_user_id'), isFalse);
    expect(find.text('Tâche créée avec succès'), findsOneWidget);
  });

  testWidgets('tâche corrective sans titre : erreur, aucun envoi', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await tester.tap(find.byTooltip('Créer une tâche corrective'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText).first, '');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Créer'));
    await tester.pumpAndSettle();
    expect(find.text('Titre requis'), findsOneWidget);
    expect(callsOf(app, 'POST'), isEmpty);
  });

  testWidgets('ouvrir une intervention : écran de création', (tester) async {
    final (app, _) = await _open(tester);
    await tester.tap(find.byTooltip('Actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ouvrir une intervention'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.agencyInterventionNew);
  });

  testWidgets('suppression : confirmation, DELETE puis message', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await tester.tap(find.byTooltip('Actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer l’incident'));
    await tester.pumpAndSettle();
    expect(
      find.text('Supprimer cet incident ? Cette action est irréversible.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(callsOf(app, 'DELETE'), isEmpty);
    await tester.tap(find.byTooltip('Actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer l’incident'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oui, supprimer'));
    await tester.pumpAndSettle();
    expect(
      callsOf(app, 'DELETE').single.path,
      '$incidentsPath/$createdIncidentId',
    );
    expect(find.text('Incident supprimé'), findsWidgets);
    expect(find.text('Retour aux incidents'), findsOneWidget);
  });

  testWidgets('comptable : lecture seule, aucune action', (tester) async {
    final server = IncidentsApi()..roles = 'agency/roles_accountant';
    await _open(tester, server: server);
    expect(find.text('Tâches correctives'), findsOneWidget);
    expect(find.byTooltip('Actions'), findsNothing);
    expect(find.byTooltip('Créer une tâche corrective'), findsNothing);
  });

  testWidgets('incident introuvable : message du serveur', (tester) async {
    await _open(tester, id: '01a29e43-94ff-7000-8000-000000000000');
    expect(find.text('Chargement impossible'), findsOneWidget);
    expect(
      find.text("Cet incident n'existe pas dans votre organisation."),
      findsOneWidget,
    );
  });

  for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (320.0, 2.0)]) {
    testWidgets('${width.toInt()} px, texte ×$scale : aucun débordement', (
      tester,
    ) async {
      await _open(tester, size: Size(width, 3600), textScale: scale);
      await tester.tap(find.byTooltip('Créer une tâche corrective'));
      await tester.pumpAndSettle();
      expect(find.text('Créer'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
