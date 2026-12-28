import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/shared/planche/planche.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import '../../../helpers/maintenance_api.dart' show natureId, unitId;
import '../../../helpers/wheel.dart';
import 'maintenance_board_api.dart';

Future<(Harness, MaintenanceBoardApi)> _open(
  WidgetTester tester, {
  MaintenanceBoardApi? server,
  Size size = const Size(390, 2400),
  double textScale = 1,
}) async {
  final (app, api) = await openMaintenance(
    tester,
    RouteName.agencyMaintenanceHome,
    server: server,
    size: size,
    textScale: textScale,
  );
  await tapAt(tester, find.byTooltip('Ajouter à la maintenance'));
  app.api.calls.clear();
  return (app, api);
}

Finder _select(String label) => find.byWidgetPredicate(
  (widget) => widget is PlancheSelectField && widget.semanticLabel == label,
);

Finder _input(String label) => find.descendant(
  of: find.byWidgetPredicate(
    (widget) => widget is PlancheTextInput && widget.semanticLabel == label,
  ),
  matching: find.byType(EditableText),
);

Future<void> _pick(WidgetTester tester, String field, String option) async {
  await tapAt(tester, _select(field));
  await tapAt(tester, find.text(option));
}

Future<void> _type(WidgetTester tester, String field, String value) async {
  await tester.ensureVisible(_input(field));
  await tester.enterText(_input(field), value);
  await tester.pump();
}

Future<void> _day(WidgetTester tester, String field, DateTime day) async {
  await tapAt(tester, _select(field));
  await pickOnWheel(tester, day);
}

Future<void> _submit(WidgetTester tester, String label) =>
    tapAt(tester, find.text(label));

void main() {
  testWidgets('chargé : segments et champs de l’intervention', (tester) async {
    await _open(tester);
    for (final text in [
      'Ajouter à la maintenance',
      'Intervention',
      'Équipement',
      'Plan',
      'Équipement concerné',
      'Pièce concernée',
      'Échéance',
      'Urgente',
      'Normale',
      'Basse',
      'Créer l’intervention',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }
    for (final label in ['Lot', 'Nature', 'Titre', 'Description', 'Priorité']) {
      expect(
        find.textContaining(label, findRichText: true),
        findsWidgets,
        reason: label,
      );
    }
    expect(find.text('Choisir'), findsNWidgets(4));
  });

  testWidgets('formulaire vide : champs requis signalés, aucune écriture', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await _submit(tester, 'Créer l’intervention');
    expect(find.text('Lot requis'), findsOneWidget);
    expect(find.text('Nature requise'), findsOneWidget);
    expect(find.text('Au moins 3 caractères'), findsNWidgets(2));
    expect(writes(app), isEmpty);
  });

  testWidgets('intervention : saisie complète, POST puis retour au tableau', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await _pick(tester, 'Lot', 'Résidence Le Roux');
    expect(find.text('Résidence Le Roux · LOT-49335'), findsOneWidget);
    await _pick(tester, 'Nature', 'Plomberie');
    await _type(tester, 'Titre', 'Entretien annuel');
    await _type(tester, 'Description', 'Contrôle complet de la chaudière');
    await _pick(tester, 'Équipement concerné', 'Chaudière Saunier Duval');
    await _type(tester, 'Pièce concernée', 'Cellier');
    await _day(tester, 'Échéance', DateTime(2026, 11, 30));
    await tapAt(tester, find.text('Urgente'));
    await _submit(tester, 'Créer l’intervention');
    final post = writes(app).single;
    expect(post.path, endsWith('/interventions'));
    expect(post.headers?['Idempotency-Key'], hasLength(greaterThan(7)));
    expect(
      post.body,
      allOf([
        containsPair('unit_id', unitId),
        containsPair('nature_term_id', natureId),
        containsPair('title', 'Entretien annuel'),
        containsPair('description', 'Contrôle complet de la chaudière'),
        containsPair('equipment_id', equipmentId),
        containsPair('room', 'Cellier'),
        containsPair('due_on', '2026-11-30'),
        containsPair('priority', 'urgent'),
      ]),
    );
    expect(find.text('Intervention créée avec succès'), findsOneWidget);
    expect(find.text('Durée moyenne'), findsOneWidget);
  });

  testWidgets('échéance : date passée refusée côté client', (tester) async {
    final (app, _) = await _open(tester);
    await _pick(tester, 'Lot', 'Résidence Le Roux');
    await _pick(tester, 'Nature', 'Plomberie');
    await _type(tester, 'Titre', 'Entretien annuel');
    await _type(tester, 'Description', 'Contrôle complet');
    await _day(tester, 'Échéance', DateTime(2026, 11));
    await _submit(tester, 'Créer l’intervention');
    expect(find.text('Aujourd’hui ou plus tard'), findsOneWidget);
    expect(find.text('01/11/2026'), findsOneWidget);
    expect(writes(app), isEmpty);
    await tapAt(tester, find.byTooltip('Effacer : Échéance'));
    expect(find.text('Aujourd’hui ou plus tard'), findsNothing);
  });

  testWidgets('changer de type vide les champs saisis', (tester) async {
    await _open(tester);
    await _type(tester, 'Titre', 'Entretien annuel');
    await tapAt(tester, find.text('Équipement').first);
    await tapAt(tester, find.text('Plan'));
    await tapAt(tester, find.text('Intervention').first);
    expect(find.text('Entretien annuel'), findsNothing);
    expect(find.text('Choisir'), findsNWidgets(4));
  });

  testWidgets('équipement : propriété et nom requis puis POST', (tester) async {
    final (app, _) = await _open(tester);
    await tapAt(tester, find.text('Équipement').first);
    expect(find.text('Créer l’équipement'), findsOneWidget);
    expect(find.text('Priorité'), findsNothing);
    await _submit(tester, 'Créer l’équipement');
    expect(find.text('Propriété requise'), findsOneWidget);
    expect(find.text('Au moins 2 caractères'), findsOneWidget);
    expect(writes(app), isEmpty);

    await _pick(tester, 'Propriété', 'Résidence Roy');
    expect(find.text('Résidence Roy · Lyon'), findsOneWidget);
    await _type(tester, 'Nom de l’équipement', 'Chaudière');
    await _type(tester, 'Marque', 'Saunier Duval');
    await _type(tester, 'Modèle', 'ThemaPlus F30');
    await _type(tester, 'Numéro de série', 'SD-1');
    await _pick(tester, 'Catégorie', 'CVC');
    await _day(tester, 'Date d’installation', DateTime(2019, 3, 14));
    await _day(tester, 'Fin de garantie', DateTime(2029, 3, 14));
    await _type(tester, 'Notes', 'Dans le cellier');
    await _submit(tester, 'Créer l’équipement');
    final post = writes(app).single;
    expect(post.path, endsWith('/equipment'));
    expect(post.headers?['Idempotency-Key'], hasLength(greaterThan(7)));
    expect(
      post.body,
      allOf([
        containsPair('name', 'Chaudière'),
        containsPair('brand', 'Saunier Duval'),
        containsPair('model', 'ThemaPlus F30'),
        containsPair('serial_number', 'SD-1'),
        containsPair('category', 'hvac'),
        containsPair('installed_on', '2019-03-14'),
        containsPair('warranty_ends_on', '2029-03-14'),
        containsPair('notes', 'Dans le cellier'),
      ]),
    );
    expect(find.text('Équipement créé avec succès'), findsOneWidget);
  });

  testWidgets('équipement : fin de garantie avant l’installation refusée', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await tapAt(tester, find.text('Équipement').first);
    await _pick(tester, 'Propriété', 'Résidence Roy');
    await _type(tester, 'Nom de l’équipement', 'Chaudière');
    await _day(tester, 'Date d’installation', DateTime(2019, 3, 14));
    await _day(tester, 'Fin de garantie', DateTime(2018, 3, 14));
    await _submit(tester, 'Créer l’équipement');
    expect(find.text('Après la date d’installation'), findsOneWidget);
    expect(writes(app), isEmpty);
  });

  testWidgets('plan : équipement et titre requis, checklist, POST', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await tapAt(tester, find.text('Plan'));
    await _submit(tester, 'Créer le plan');
    expect(find.text('Équipement requis'), findsOneWidget);
    expect(find.text('Au moins 3 caractères'), findsOneWidget);
    expect(writes(app), isEmpty);

    await _pick(tester, 'Équipement', 'Chaudière Saunier Duval');
    await _type(tester, 'Titre du plan', 'Contrôle de la VMC');
    await _type(tester, 'Description', 'Contrôle annuel');
    await _pick(tester, 'Fréquence', 'Annuel');
    await _type(tester, 'Durée estimée (minutes)', '60');
    await _pick(tester, 'Assigner à', 'Esther Sossoukpé');
    await tapAt(tester, find.text('Basse'));
    await _type(tester, 'Nouvel élément de checklist', 'Nettoyer');
    await tapAt(tester, find.byTooltip('Ajouter à la checklist'));
    await _type(tester, 'Nouvel élément de checklist', 'Contrôler le débit');
    await tapAt(tester, find.byTooltip('Ajouter à la checklist'));
    expect(find.text('Nettoyer'), findsOneWidget);
    await tapAt(tester, find.byTooltip('Retirer Nettoyer'));
    expect(find.text('Nettoyer'), findsNothing);
    await _submit(tester, 'Créer le plan');
    final post = writes(app).single;
    expect(post.path, endsWith('/maintenance-plans'));
    expect(
      post.body,
      allOf([
        containsPair('equipment_id', equipmentId),
        containsPair('title', 'Contrôle de la VMC'),
        containsPair('description', 'Contrôle annuel'),
        containsPair('frequency', 'annual'),
        containsPair('estimated_minutes', 60),
        containsPair('priority', 'low'),
        containsPair('checklist', ['Contrôler le débit']),
        contains('assignee_user_id'),
      ]),
    );
    expect(find.text('Plan créé avec succès'), findsOneWidget);
  });

  testWidgets('refus 422 : message du serveur, formulaire conservé', (
    tester,
  ) async {
    final server = MaintenanceBoardApi()
      ..script['POST /interventions'] = [
        apiProblem('agency/maintenance/problem_validation', status: 422),
      ];
    final (app, _) = await _open(tester, server: server);
    await _pick(tester, 'Lot', 'Résidence Le Roux');
    await _pick(tester, 'Nature', 'Plomberie');
    await _type(tester, 'Titre', 'Entretien annuel');
    await _type(tester, 'Description', 'Contrôle complet');
    await _submit(tester, 'Créer l’intervention');
    expect(writes(app), hasLength(1));
    expect(
      find.text('Le champ nom doit contenir au moins 2 caractères.'),
      findsOneWidget,
    );
    expect(find.text('Intervention créée avec succès'), findsNothing);
    expect(find.text('Créer l’intervention'), findsOneWidget);
  });

  testWidgets('panne réseau : la reprise rejoue la même clé', (tester) async {
    final server = MaintenanceBoardApi()
      ..script['POST /equipment'] = [networkFailure()];
    final (app, _) = await _open(tester, server: server);
    await tapAt(tester, find.text('Équipement').first);
    await _pick(tester, 'Propriété', 'Résidence Roy');
    await _type(tester, 'Nom de l’équipement', 'Chaudière');
    await _submit(tester, 'Créer l’équipement');
    expect(find.text('Équipement créé avec succès'), findsNothing);
    await _submit(tester, 'Créer l’équipement');
    final keys = [
      for (final call in writes(app)) call.headers?['Idempotency-Key'],
    ];
    expect(keys, hasLength(2));
    expect(keys.first, keys.last);
    expect(find.text('Équipement créé avec succès'), findsOneWidget);
  });

  testWidgets('lecture des listes en échec : message puis Réessayer', (
    tester,
  ) async {
    final server = MaintenanceBoardApi()
      ..script['GET /properties'] = [networkFailure()];
    await _open(tester, server: server);
    expect(find.text('Chargement impossible'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Créer l’intervention'), findsOneWidget);
  });

  for (final (size, scale) in [
    (const Size(375, 800), 1.0),
    (const Size(320, 800), 1.0),
    (const Size(320, 800), 2.0),
  ]) {
    testWidgets('sans débordement à ${size.width.toInt()} x$scale', (
      tester,
    ) async {
      await _open(tester, size: size, textScale: scale);
      await _submit(tester, 'Créer l’intervention');
      expect(tester.takeException(), isNull);
      await tapAt(tester, find.text('Équipement').first);
      await _submit(tester, 'Créer l’équipement');
      expect(tester.takeException(), isNull);
      await tapAt(tester, find.text('Plan'));
      await _submit(tester, 'Créer le plan');
      expect(tester.takeException(), isNull);
    });
  }
}
