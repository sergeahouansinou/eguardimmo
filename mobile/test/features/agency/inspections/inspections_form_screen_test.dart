import 'package:eguardimmo/features/agency/shared/planche/planche.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import '../../../helpers/wheel.dart';
import 'inspections_harness.dart';

Future<(Harness, InspectionsApi)> _open(
  WidgetTester tester, {
  InspectionsApi? server,
  Size size = const Size(390, 2400),
  double textScale = 1,
}) => openInspections(
  tester,
  newRoute,
  server: server,
  size: size,
  textScale: textScale,
);

Future<void> _pickLease(WidgetTester tester) async {
  await tapText(tester, 'Sélectionner un bail');
  await tester.tap(find.text('Édouard Gillet, Léa Gillet').first);
  await tester.pumpAndSettle();
}

Finder get _dateField => find.byWidgetPredicate(
  (w) => w is PlancheSelectField && w.semanticLabel == 'Date de réalisation',
);

String? _shownDate(WidgetTester tester) =>
    tester.widget<PlancheSelectField>(_dateField).value;

void main() {
  setUpInspections();

  testWidgets('formulaire vide : sections, valeurs par défaut, champs requis', (
    tester,
  ) async {
    await _open(tester);
    for (final text in [
      'Nouvel état des lieux',
      'Entrée du jour',
      'Depuis l’entrée',
      'Dicter',
      'État des lieux d’entrée',
      'Sélectionner un bail',
      'Les parties',
      'L’agence',
      'Commissaire de justice',
      'Créer l’état des lieux',
      '1',
      'champ requis',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }
    expect(_shownDate(tester), '21/12/2026');
    expect(find.text('Sortie conforme à l’entrée'), findsNothing);
  });

  testWidgets('sans bail : erreur sous le champ, aucun envoi', (tester) async {
    final (app, _) = await _open(tester);
    await tapText(tester, 'Créer l’état des lieux');
    expect(find.text('Choisissez le bail de ce logement.'), findsOneWidget);
    expect(callsOf(app, 'POST'), isEmpty);
  });

  testWidgets('date : roulette bornée au jour, la date choisie est envoyée', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await _pickLease(tester);
    await tester.tap(_dateField);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker))
          .maximumDate,
      DateTime(2026, 12, 21),
    );
    await pickOnWheel(tester, DateTime(2026, 12, 18));
    expect(_shownDate(tester), '18/12/2026');
    await tapText(tester, 'Créer l’état des lieux');
    expect(
      (callsOf(app, 'POST').single.body! as Map)['performed_on'],
      '2026-12-18',
    );
  });

  testWidgets('type sortie : le champ de conformité apparaît', (tester) async {
    await _open(tester);
    await tapText(tester, 'État des lieux d’entrée');
    await tester.tap(find.text('État des lieux de sortie').last);
    await tester.pumpAndSettle();
    expect(find.text('Sortie conforme à l’entrée'), findsOneWidget);
    expect(find.text('À préciser'), findsOneWidget);
  });

  testWidgets('création d’une entrée : corps envoyé, toast et retour', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await _pickLease(tester);
    expect(find.text('Actif'), findsWidgets);
    await tapText(tester, 'Les parties');
    await tapText(tester, 'Créer l’état des lieux');
    final post = callsOf(app, 'POST').single;
    expect(
      post.path.endsWith(
        '/leases/01a1ef81-4fb4-70fa-a070-6b296b02b3e9/inspections',
      ),
      isTrue,
    );
    final body = post.body! as Map<String, Object?>;
    expect(body['kind'], 'entry');
    expect(body['performed_on'], '2026-12-21');
    expect(body['performed_by'], 'parties');
    expect(body.containsKey('exit_matches_entry'), isFalse);
    expect(body['client_id'], isA<String>());
    expect(find.text('État des lieux créé'), findsOneWidget);
    expect(app.router.current.name, isNot(newRoute));
  });

  testWidgets('création d’une sortie : conformité envoyée', (tester) async {
    final (app, _) = await _open(tester);
    await tapText(tester, 'État des lieux d’entrée');
    await tester.tap(find.text('État des lieux de sortie').last);
    await tester.pumpAndSettle();
    await _pickLease(tester);
    await tapText(tester, 'Non');
    await tapText(tester, 'Créer l’état des lieux');
    final body = callsOf(app, 'POST').single.body! as Map<String, Object?>;
    expect(body['kind'], 'exit');
    expect(body['exit_matches_entry'], false);
  });

  testWidgets('refus du serveur : message affiché, écran conservé', (
    tester,
  ) async {
    final server = InspectionsApi();
    final (app, _) = await _open(tester, server: server);
    await _pickLease(tester);
    server.script['POST /leases/01a1ef81-4fb4-70fa-a070-6b296b02b3e9/inspections'] =
        [problem(422, 'validation_failed', 'La date est invalide.')];
    await tapText(tester, 'Créer l’état des lieux');
    expect(find.text('La date est invalide.'), findsOneWidget);
    expect(app.router.current.name, newRoute);
  });

  testWidgets(
    '« Entrée du jour » sans bail du jour : message, rien ne change',
    (tester) async {
      await _open(tester);
      await tapText(tester, 'Entrée du jour');
      expect(find.text('Aucun bail ne débute aujourd’hui.'), findsOneWidget);
      expect(find.text('Sélectionner un bail'), findsOneWidget);
    },
  );

  testWidgets('« Entrée du jour » reprend le bail du jour, annulable', (
    tester,
  ) async {
    final leases = apiFixture('agency/leases')! as Map<String, Object?>;
    final first = ((leases['data']! as List).first as Map<String, Object?>);
    final today = {
      ...leases,
      'data': [
        {...first, 'starts_on': '2026-12-21'},
      ],
    };
    final server = InspectionsApi()..script['GET /leases'] = [today];
    await _open(tester, server: server);
    await tapText(tester, 'Entrée du jour');
    expect(
      find.text('Bail, date et intervenant repris de l’agenda.'),
      findsOneWidget,
    );
    expect(find.text('Sélectionner un bail'), findsNothing);
    await tapText(tester, 'Annuler');
    expect(find.text('Sélectionner un bail'), findsOneWidget);
  });

  testWidgets('« Depuis l’entrée » sans entrée à reprendre : message', (
    tester,
  ) async {
    await _open(tester);
    await tapText(tester, 'Depuis l’entrée');
    expect(find.text('Aucun état d’entrée à reprendre.'), findsOneWidget);
  });

  testWidgets('baux illisibles : message puis Réessayer', (tester) async {
    final server = InspectionsApi()..script['GET /leases'] = [networkFailure()];
    await _open(tester, server: server);
    expect(find.text('Chargement impossible'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Sélectionner un bail'), findsOneWidget);
  });

  testWidgets('micro des notes : indication de dictée', (tester) async {
    await _open(tester);
    await tester.tap(find.byTooltip('Dicter les notes'));
    await tester.pumpAndSettle();
    expect(find.textContaining('saisie vocale'), findsOneWidget);
  });

  for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (320.0, 2.0)]) {
    testWidgets('sans débordement à ${width.toInt()} px, texte ×$scale', (
      tester,
    ) async {
      await _open(tester, size: Size(width, 2800), textScale: scale);
      expect(tester.takeException(), isNull);
      await _pickLease(tester);
      expect(tester.takeException(), isNull);
      expect(find.byType(PlancheDock), findsOneWidget);
    });
  }
}
