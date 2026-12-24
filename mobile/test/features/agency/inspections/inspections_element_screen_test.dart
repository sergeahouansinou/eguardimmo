import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/services/photo_picker.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'inspections_harness.dart';

Future<(Harness, InspectionsApi)> _open(
  WidgetTester tester, {
  InspectionsApi? server,
  Size size = const Size(390, 2400),
  double textScale = 1,
  PickedPhoto? photo,
}) => openInspections(
  tester,
  elementRoute,
  arguments: const ResourceArgs(entryId),
  server: server,
  size: size,
  textScale: textScale,
  photo: photo,
);

Future<void> _pick(WidgetTester tester, String field, String option) async {
  await tapText(tester, field);
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}

Future<void> _fill(WidgetTester tester) async {
  await _pick(tester, 'Sélectionner une zone', 'Salon');
  await _pick(tester, 'Sélectionner un type', 'Murs');
  await _pick(tester, 'Sélectionner un statut', 'Endommagé');
}

PickedPhoto get _photo => (bytes: photoPng, name: 'mur.png');

void main() {
  setUpInspections();

  testWidgets('formulaire vide : champs, photos 0/5, bouton d’ajout', (
    tester,
  ) async {
    await _open(tester);
    for (final text in [
      'Ajouter un élément',
      'Sélectionner une zone',
      'Sélectionner un type',
      'Sélectionner un statut',
      'Photos (0/5)',
      'Ajouter l’élément',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }
    for (final label in [
      'Zone / Pièce',
      'Type d’élément',
      'Statut',
      'Commentaire',
      'Relevé compteur (optionnel)',
    ]) {
      expect(
        find.textContaining(label, findRichText: true),
        findsWidgets,
        reason: label,
      );
    }
  });

  testWidgets('champs requis : erreurs sous les champs, aucun envoi', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await tapText(tester, 'Ajouter l’élément');
    expect(find.text('Choisissez la pièce inspectée.'), findsOneWidget);
    expect(find.text('Choisissez le type d’élément.'), findsOneWidget);
    expect(find.text('Choisissez l’état de l’élément.'), findsOneWidget);
    expect(callsOf(app, 'POST'), isEmpty);
  });

  testWidgets('relevé illisible : message sous le champ, aucun envoi', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await _fill(tester);
    await tester.enterText(find.byType(EditableText).last, 'abc');
    await tester.pumpAndSettle();
    expect(
      find.text('Saisissez un nombre, par exemple 142,38.'),
      findsOneWidget,
    );
    await tapText(tester, 'Ajouter l’élément');
    expect(callsOf(app, 'POST'), isEmpty);
  });

  testWidgets('ajout : multipart complet avec photo, retour à la fiche', (
    tester,
  ) async {
    final (app, _) = await _open(tester, photo: _photo);
    await _fill(tester);
    await tester.enterText(
      find.byType(EditableText).at(0),
      'Rayure près de la fenêtre',
    );
    await tester.enterText(find.byType(EditableText).last, '142,38');
    await tapText(tester, 'Ajouter');
    await tester.tap(find.text('Galerie'));
    await tester.pumpAndSettle();
    expect(find.text('Photos (1/5)'), findsOneWidget);
    final submit = find.text('Ajouter l’élément');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Élément ajouté à l’état des lieux'), findsOneWidget);
    await tester.pumpAndSettle();
    final post = callsOf(app, 'POST').single;
    expect(post.path.endsWith('/inspections/$entryId/elements'), isTrue);
    expect(firstFormField(post, 'zone'), 'Salon');
    expect(firstFormField(post, 'type'), 'Murs');
    expect(firstFormField(post, 'condition'), 'damaged');
    expect(firstFormField(post, 'comment'), 'Rayure près de la fenêtre');
    expect(firstFormField(post, 'meter_reading'), '142.38');
    expect(firstFormField(post, 'client_id'), isA<String>());
    expect(formFiles(post).map((f) => f.key), ['photos[0]']);
    expect(formFiles(post).single.value.filename, 'mur.png');
    expect(find.text('Ajouter un élément'), findsNothing);
  });

  testWidgets('retirer une photo la retire du bandeau', (tester) async {
    await _open(tester, photo: _photo);
    await tapText(tester, 'Ajouter');
    await tester.tap(find.text('Galerie'));
    await tester.pumpAndSettle();
    expect(find.text('Photos (1/5)'), findsOneWidget);
    await tester.tap(find.byTooltip('Retirer la photo 1'));
    await tester.pumpAndSettle();
    expect(find.text('Photos (0/5)'), findsOneWidget);
  });

  testWidgets('sixième photo refusée avec le message de limite', (
    tester,
  ) async {
    await _open(tester, photo: _photo);
    for (var i = 0; i < 5; i++) {
      await tapText(tester, 'Ajouter');
      await tester.tap(find.text('Galerie'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Photos (5/5)'), findsOneWidget);
    await tapText(tester, 'Ajouter');
    await tester.tap(find.text('Galerie'));
    await tester.pumpAndSettle();
    expect(find.text('Maximum 5 photos'), findsOneWidget);
  });

  testWidgets('serveur : refus de validation affiché, formulaire conservé', (
    tester,
  ) async {
    final server = InspectionsApi()
      ..script['POST /inspections/$entryId/elements'] = [
        apiProblem('agency/inspections/problem_validation_failed', status: 422),
      ];
    final (app, _) = await _open(tester, server: server);
    await _fill(tester);
    await tapText(tester, 'Ajouter l’élément');
    expect(app.router.current.name, elementRoute);
    expect(find.text('Ajouter l’élément'), findsOneWidget);
  });

  testWidgets('créer une zone : POST, zone sélectionnée, message', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await tester.tap(find.byTooltip('Créer une zone'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText).last, 'Terrasse');
    await tester.tap(find.text('Créer'));
    await tester.pumpAndSettle();
    final post = callsOf(app, 'POST').single;
    expect(post.path.endsWith('/inspection-zones'), isTrue);
    expect((post.body! as Map)['name'], 'Terrasse');
    expect(find.text('Zone « Terrasse » créée'), findsOneWidget);
    expect(find.text('Sélectionner une zone'), findsNothing);
  });

  testWidgets('créer un type : POST puis type sélectionné', (tester) async {
    final (app, _) = await _open(tester);
    await tester.tap(find.byTooltip('Créer un type d’élément'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText).last, 'Rideau');
    await tester.tap(find.text('Créer'));
    await tester.pumpAndSettle();
    final post = callsOf(app, 'POST').single;
    expect(post.path.endsWith('/inspection-element-types'), isTrue);
    expect(find.text('Type « Rideau » créé'), findsOneWidget);
    expect(find.text('Sélectionner un type'), findsNothing);
  });

  testWidgets('micro du commentaire : indication de dictée', (tester) async {
    await _open(tester);
    await tester.tap(find.byTooltip('Dicter le commentaire'));
    await tester.pumpAndSettle();
    expect(find.textContaining('saisie vocale'), findsOneWidget);
  });

  testWidgets('catalogues illisibles : message puis Réessayer', (tester) async {
    final server = InspectionsApi()
      ..script['GET /inspection-zones'] = [networkFailure()];
    await _open(tester, server: server);
    expect(find.text('Chargement impossible'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Sélectionner une zone'), findsOneWidget);
  });

  for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (320.0, 2.0)]) {
    testWidgets('sans débordement à ${width.toInt()} px, texte ×$scale', (
      tester,
    ) async {
      await _open(
        tester,
        size: Size(width, 2400),
        textScale: scale,
        photo: _photo,
      );
      await _fill(tester);
      expect(tester.takeException(), isNull);
      await tapText(tester, 'Ajouter');
      await tester.tap(find.text('Galerie'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
