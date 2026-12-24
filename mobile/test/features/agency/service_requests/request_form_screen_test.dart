import 'package:eguardimmo/features/agency/inspections/widgets/inspection_mic_button.dart';
import 'package:eguardimmo/features/agency/shared/planche/planche.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'requests_harness.dart';

Future<(Harness, RequestsApi)> _open(
  WidgetTester tester, {
  RequestsApi? server,
  Size size = const Size(390, 2600),
  double textScale = 1,
}) => openRequests(
  tester,
  formRoute,
  server: server,
  size: size,
  textScale: textScale,
);

Future<void> _pickUnit(WidgetTester tester) async {
  await tapText(tester, 'Choisir un lot');
  await tester.tap(find.text('LOT-61222'));
  await tester.pumpAndSettle();
}

Future<void> _pickNature(WidgetTester tester) async {
  await tapText(tester, 'Choisir une nature');
  await tester.tap(find.text('Plomberie'));
  await tester.pumpAndSettle();
}

Future<void> _fill(WidgetTester tester, String hint, String text) async {
  final field = find.widgetWithText(TextField, hint);
  await tester.ensureVisible(field.first);
  await tester.enterText(field.first, text);
  await tester.pumpAndSettle();
}

Future<void> _submit(WidgetTester tester) async {
  await tapText(tester, 'Créer la demande');
}

void main() {
  testWidgets('formulaire vide : sections, champs, aide et compteur', (
    tester,
  ) async {
    await _open(tester);
    for (final text in [
      'Nouvelle demande',
      'Dicter',
      'Dernière demande',
      'Lot concerné',
      'Choisir un lot',
      'Partie commune',
      'Classification',
      'Choisir une nature',
      'Urgence signalée',
      'Rapidement',
      'Demande',
      'Décrivez le problème en détail…',
      'Ajouter des détails · 2 champs facultatifs',
      'Le mandat de gestion du lot est retrouvé automatiquement. La demande est créée par l’équipe.',
      'Créer la demande',
      '4',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }
    for (final label in ['Lot', 'Nature', 'Priorité', 'Titre', 'Description']) {
      expect(find.textContaining(label), findsWidgets, reason: label);
    }
    expect(find.text('champs requis'), findsOneWidget);
  });

  testWidgets('envoi à vide : erreurs de champ, aucune écriture', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await _submit(tester);
    for (final text in [
      'Lot requis',
      'Nature requise',
      'Titre requis (3 caractères minimum)',
      'Description requise (3 caractères minimum)',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(callsOf(app, 'POST'), isEmpty);
  });

  testWidgets('feuille des lots : recherche et sélection', (tester) async {
    final (app, _) = await _open(tester);
    await tapText(tester, 'Choisir un lot');
    expect(find.text('Sélectionner un lot'), findsOneWidget);
    expect(find.text('LOT-61222'), findsOneWidget);
    expect(find.text('Résidence Gaillard'), findsOneWidget);
    await tester.tap(find.text('LOT-61222'));
    await tester.pumpAndSettle();
    expect(find.text('Choisir un lot'), findsNothing);
    expect(
      app.api.calls.where((c) => c.path.endsWith('/interventions/context')),
      isNotEmpty,
    );
  });

  testWidgets('feuille des natures : libellés du catalogue', (tester) async {
    await _open(tester);
    await tapText(tester, 'Choisir une nature');
    expect(find.text('Nature de la demande'), findsOneWidget);
    for (final nature in ['Plomberie', 'Électricité', 'Chauffage', 'Autre']) {
      expect(find.text(nature), findsOneWidget, reason: nature);
    }
  });

  testWidgets('détails facultatifs : pièce et disponibilités', (tester) async {
    await _open(tester);
    expect(find.text('Pièce concernée'), findsNothing);
    await tapText(tester, 'Ajouter des détails · 2 champs facultatifs');
    expect(find.text('Pièce concernée'), findsOneWidget);
    expect(find.text('Disponibilités du locataire'), findsOneWidget);
    expect(find.text('Ex. Cuisine'), findsOneWidget);
    expect(find.text('Ex. Soirs après 18 h'), findsOneWidget);
  });

  testWidgets('création : POST complet avec clé d’idempotence', (tester) async {
    final (app, _) = await _open(tester);
    await _pickUnit(tester);
    await _pickNature(tester);
    await tester.tap(find.text('Urgente').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rapidement'));
    await tester.pumpAndSettle();
    await _fill(tester, 'Ex. Fuite sous l’évier', 'Fuite sous l’évier');
    await _fill(
      tester,
      'Décrivez le problème en détail…',
      'De l’eau coule sous l’évier.',
    );
    await tapText(tester, 'Ajouter des détails · 2 champs facultatifs');
    await _fill(tester, 'Ex. Cuisine', 'Cuisine');
    await _fill(tester, 'Ex. Soirs après 18 h', 'Soirs après 18 h');
    await _submit(tester);

    final call = callsOf(app, 'POST').single;
    expect(call.path, endsWith('/interventions'));
    expect(call.body, {
      'nature_term_id': plumbingId,
      'title': 'Fuite sous l’évier',
      'description': 'De l’eau coule sous l’évier.',
      'unit_id': unitId,
      'room': 'Cuisine',
      'availability': 'Soirs après 18 h',
      'priority': 'urgent',
      'reported_urgency': 'soon',
    });
    expect(call.headers, contains('Idempotency-Key'));
  });

  testWidgets('partie commune : le bail du lot porte la demande', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await _pickUnit(tester);
    await _pickNature(tester);
    await tester.tap(find.byType(PlancheSwitch));
    await tester.pumpAndSettle();
    await _fill(tester, 'Ex. Fuite sous l’évier', 'Interphone muet');
    await _fill(tester, 'Décrivez le problème en détail…', 'Plus de son.');
    await _submit(tester);

    final body = callsOf(app, 'POST').single.body! as Map<String, Object?>;
    expect(body['common_area'], isTrue);
    expect(body.containsKey('unit_id'), isFalse);
    expect(body['lease_id'], isNotNull);
  });

  testWidgets('refus du serveur : message en toast, formulaire conservé', (
    tester,
  ) async {
    final server = RequestsApi()
      ..script['POST /interventions'] = [
        apiProblem(
          'agency/service_requests/problem_qualify_invalid',
          status: 422,
        ),
      ];
    final (app, _) = await _open(tester, server: server);
    await _pickUnit(tester);
    await _pickNature(tester);
    await _fill(tester, 'Ex. Fuite sous l’évier', 'Fuite');
    await _fill(tester, 'Décrivez le problème en détail…', 'Fuite sous évier');
    await tester.ensureVisible(find.text('Créer la demande'));
    await tester.tap(find.text('Créer la demande'));
    await tester.pump();
    await tester.pump();
    expect(callsOf(app, 'POST'), hasLength(1));
    expect(find.textContaining('invalide'), findsWidgets);
    await tester.pumpAndSettle();
    expect(find.text('Nouvelle demande'), findsOneWidget);
  });

  testWidgets('catalogue en échec : message puis Réessayer', (tester) async {
    final server = RequestsApi()
      ..script['GET /catalog/vocabularies/intervention_nature/terms'] = [
        networkFailure(),
        networkFailure(),
        networkFailure(),
      ];
    await _open(tester, server: server);
    expect(find.text('Chargement impossible'), findsOneWidget);
    await tapText(tester, 'Réessayer');
    expect(find.text('Choisir une nature'), findsOneWidget);
  });

  testWidgets('Dicter : rappel de la dictée du clavier', (tester) async {
    await _open(tester);
    await tester.tap(find.text('Dicter').first);
    await tester.pump();
    expect(find.text(dictationHint), findsOneWidget);
  });

  testWidgets('Dernière demande : reprend nature et priorité puis annule', (
    tester,
  ) async {
    final server = RequestsApi()
      ..script['GET /interventions?per_page=1'] = [
        {
          'data': [(reqObject('list')['data']! as List<Object?>).first],
          'links': {'first': null, 'last': null, 'prev': null, 'next': null},
          'meta': {'per_page': 1},
        },
      ];
    await _open(tester, server: server);
    await tapText(tester, 'Dernière demande');
    expect(find.text('Repris de la dernière demande.'), findsOneWidget);
    expect(find.text('Plomberie'), findsOneWidget);
    await tapText(tester, 'Annuler');
    expect(find.text('Choisir une nature'), findsOneWidget);
  });

  for (final (size, scale) in [
    (const Size(375, 2600), 1.0),
    (const Size(320, 2600), 1.0),
    (const Size(320, 3600), 2.0),
  ]) {
    testWidgets('aucun débordement à ${size.width.toInt()} px ×$scale', (
      tester,
    ) async {
      await _open(tester, size: size, textScale: scale);
      expect(tester.takeException(), isNull);
      await _submit(tester);
      await tapText(tester, 'Ajouter des détails · 2 champs facultatifs');
      expect(tester.takeException(), isNull);
    });
  }
}
