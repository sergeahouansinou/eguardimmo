import 'package:eguardimmo/features/agency/inspections/widgets/inspection_mic_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'incidents_harness.dart';

Future<(Harness, IncidentsApi)> _open(
  WidgetTester tester, {
  IncidentsApi? server,
  Size size = const Size(390, 2400),
  double textScale = 1,
}) => openIncidents(
  tester,
  formRoute,
  server: server,
  size: size,
  textScale: textScale,
);

Future<void> _pickElement(WidgetTester tester) async {
  await tapText(tester, 'Sélectionner un élément');
  await tester.tap(find.text('Cuisine - Évier'));
  await tester.pumpAndSettle();
}

Future<void> _pickPriority(WidgetTester tester, String label) async {
  await tapText(tester, 'Niveau de priorité');
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('formulaire vide : champs, aide et compteur', (tester) async {
    await _open(tester);
    for (final text in [
      'Signaler un incident',
      'Dicter',
      'Dernier',
      'Sélectionner un élément',
      'Niveau de priorité',
      'Décrivez le problème en détail…',
      'Un incident peut être converti en intervention de maintenance depuis sa fiche.',
      'Signaler l’incident',
      'champs requis',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }
    for (final label in ['Élément d’inspection', 'Priorité', 'Description']) {
      expect(find.textContaining(label), findsWidgets, reason: label);
    }
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('feuille des éléments : libellé, état et lot', (tester) async {
    await _open(tester);
    await tapText(tester, 'Sélectionner un élément');
    expect(find.text('Cuisine - Évier'), findsOneWidget);
    expect(find.text('Endommagé · T3'), findsOneWidget);
    expect(find.text('Salon - Fenêtre'), findsOneWidget);
    expect(find.text('T3'), findsOneWidget);
  });

  testWidgets('aucun élément disponible : message dans la feuille', (
    tester,
  ) async {
    final server = IncidentsApi()..elements = 'elements_empty';
    await _open(tester, server: server);
    await tapText(tester, 'Sélectionner un élément');
    expect(find.text('Aucun élément disponible'), findsOneWidget);
  });

  testWidgets('feuille des priorités : trois niveaux', (tester) async {
    await _open(tester);
    await tapText(tester, 'Niveau de priorité');
    for (final label in ['Faible', 'Moyen', 'Élevé']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
  });

  testWidgets('envoi à vide : erreurs sous les champs, aucun appel', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await tapText(tester, 'Signaler l’incident');
    expect(find.text('Ce champ est requis'), findsNWidgets(3));
    expect(callsOf(app, 'POST'), isEmpty);
  });

  testWidgets('création complète : corps envoyé, retour et message', (
    tester,
  ) async {
    final (app, _) = await openIncidents(
      tester,
      listRoute,
      size: const Size(390, 2400),
    );
    await tester.tap(find.byTooltip('Signaler un incident'));
    await tester.pumpAndSettle();
    await _pickElement(tester);
    await _pickPriority(tester, 'Élevé');
    await tester.enterText(
      find.byType(EditableText).first,
      '  Joint détérioré sous l’évier  ',
    );
    await tester.pumpAndSettle();
    expect(find.text('champs requis'), findsNothing);
    app.api.calls.clear();
    await tester.tap(find.text('Signaler l’incident'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Incident signalé avec succès'), findsOneWidget);
    await tester.pumpAndSettle();
    final post = callsOf(app, 'POST').single;
    expect(post.path, incidentsPath);
    final body = post.body! as Map<String, Object?>;
    expect(body['unit_id'], lotId);
    expect(body['zone'], 'Cuisine');
    expect(body['element'], 'Évier');
    expect(body['condition'], 'damaged');
    expect(body['inspection_element_id'], firstElementId);
    expect(body['priority'], 'high');
    expect(body['description'], 'Joint détérioré sous l’évier');
    expect(body['client_id'], isNotEmpty);
    expect(app.router.current.name, listRoute);
  });

  testWidgets('refus du serveur : message, formulaire conservé', (
    tester,
  ) async {
    final server = IncidentsApi()
      ..script['POST /incidents'] = [
        apiProblem('agency/incidents/problem_unit_invalid', status: 422),
      ];
    final (app, _) = await _open(tester, server: server);
    await _pickElement(tester);
    await _pickPriority(tester, 'Moyen');
    await tester.enterText(find.byType(EditableText).first, 'Fuite');
    await tester.pumpAndSettle();
    await tapText(tester, 'Signaler l’incident');
    expect(
      find.text("Le lot indiqué n'existe pas dans votre organisation."),
      findsOneWidget,
    );
    expect(app.router.current.name, formRoute);
    expect(find.text('Incident signalé avec succès'), findsNothing);
  });

  testWidgets('« Dernier » : élément et priorité repris, annulable', (
    tester,
  ) async {
    final latest = incObject('list_latest');
    final row =
        (latest['data']! as List<Object?>).first! as Map<String, Object?>;
    row
      ..['unit_id'] = lotId
      ..['zone'] = 'Cuisine'
      ..['element'] = 'Évier'
      ..['priority'] = 'low';
    final server = IncidentsApi()
      ..script['GET /incidents?per_page=1'] = [latest];
    final (app, _) = await _open(tester, server: server);
    await tapText(tester, 'Dernier');
    expect(
      app.api.calls.any(
        (c) => c.path == incidentsPath && c.query?['per_page'] == 1,
      ),
      isTrue,
    );
    expect(find.text('Repris du dernier incident.'), findsOneWidget);
    expect(find.text('Cuisine - Évier'), findsOneWidget);
    expect(find.text('Faible'), findsOneWidget);
    await tapText(tester, 'Annuler');
    expect(find.text('Repris du dernier incident.'), findsNothing);
    expect(find.text('Sélectionner un élément'), findsOneWidget);
  });

  testWidgets('« Dernier » sans élément correspondant : message d’erreur', (
    tester,
  ) async {
    await _open(tester);
    await tapText(tester, 'Dernier');
    expect(
      find.text('Le dernier élément signalé ne figure plus dans la liste.'),
      findsOneWidget,
    );
    expect(find.text('Sélectionner un élément'), findsOneWidget);
  });

  testWidgets('« Dicter » : conseil de saisie vocale', (tester) async {
    await _open(tester);
    await tester.tap(find.text('Dicter').first);
    await tester.pumpAndSettle();
    expect(find.text(dictationHint), findsOneWidget);
  });

  testWidgets('lecture en échec : message puis Réessayer', (tester) async {
    final server = IncidentsApi()
      ..script['GET /incidents/elements'] = [networkFailure()];
    await _open(tester, server: server);
    expect(find.text('Chargement impossible'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Sélectionner un élément'), findsOneWidget);
  });

  for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (320.0, 2.0)]) {
    testWidgets('${width.toInt()} px, texte ×$scale : aucun débordement', (
      tester,
    ) async {
      await _open(tester, size: Size(width, 3200), textScale: scale);
      await _pickElement(tester);
      await tapText(tester, 'Signaler l’incident');
      expect(find.text('Signaler l’incident'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
