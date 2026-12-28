import 'package:eguardimmo/features/agency/shared/planche/planche.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import '../../../helpers/wheel.dart';
import 'housekeeping_harness.dart';

Future<(Harness, HousekeepingApi)> _open(
  WidgetTester tester, {
  HousekeepingApi? server,
  Size size = const Size(390, 2400),
  double textScale = 1,
}) async {
  final opened = await openHousekeeping(
    tester,
    menageRoute,
    server: server,
    size: size,
    textScale: textScale,
  );
  await tester.tap(find.byTooltip('Nouvelle tâche de ménage'));
  await tester.pumpAndSettle();
  return opened;
}

Future<void> _pickProperty(WidgetTester tester) async {
  await tapText(tester, 'Sélectionner une propriété');
  await tester.tap(find.text('Résidence Roy · Lyon'));
  await tester.pumpAndSettle();
}

Future<void> _pickChoice(
  WidgetTester tester,
  String label,
  String option,
) async {
  final field = find.byWidgetPredicate(
    (w) => w is PlancheSelectField && w.semanticLabel == label,
  );
  await tester.ensureVisible(field);
  await tester.tap(field);
  await tester.pumpAndSettle();
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}

Future<void> _pickDay(WidgetTester tester, String label, DateTime day) async {
  await tester.tap(
    find.byWidgetPredicate(
      (w) => w is PlancheSelectField && w.semanticLabel == label,
    ),
  );
  await tester.pumpAndSettle();
  await pickOnWheel(tester, day);
}

Map<String, Object?> _body(Harness app) =>
    callsOf(app, 'POST').single.body! as Map<String, Object?>;

void main() {
  testWidgets('formulaire vide : sections, valeurs par défaut, champ requis', (
    tester,
  ) async {
    await _open(tester);
    for (final text in [
      'Nouvelle tâche',
      'Refaire',
      'Propriété',
      'Sélectionner une propriété',
      'Type de tâche',
      'Départ',
      'Priorité',
      'Normale',
      'Planification',
      'Non assigné',
      'Checklist (optionnel)',
      'Notes',
      'Créer la tâche',
      'champ requis',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }
    expect(find.text('22/12/2026'), findsOneWidget);
    expect(find.byTooltip('Ajouter un élément'), findsOneWidget);
    expect(find.text('Instructions supplémentaires…'), findsOneWidget);
  });

  testWidgets('sans propriété : erreur sous le champ, aucun envoi', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await tapText(tester, 'Créer la tâche');
    expect(find.text('Propriété requise.'), findsOneWidget);
    expect(callsOf(app, 'POST'), isEmpty);
  });

  testWidgets('date : roulettes bornées d’aujourd’hui à un an', (tester) async {
    await _open(tester);
    await tester.tap(
      find.byWidgetPredicate(
        (w) => w is PlancheSelectField && w.semanticLabel == 'Date planifiée',
      ),
    );
    await tester.pumpAndSettle();
    final wheel = tester.widget<CupertinoDatePicker>(
      find.byType(CupertinoDatePicker),
    );
    expect(wheel.minimumDate, DateTime(2026, 12, 21));
    expect(wheel.maximumDate, DateTime(2027, 12, 21));
    await pickOnWheel(tester, DateTime(2027, 1, 4));
    expect(find.text('04/01/2027'), findsOneWidget);
  });

  testWidgets('bien choisi : le champ Unité apparaît avec les lots', (
    tester,
  ) async {
    await _open(tester);
    expect(find.text('Unité (optionnel)'), findsNothing);
    await _pickProperty(tester);
    expect(find.text('Résidence Roy · Lyon'), findsOneWidget);
    expect(find.text('Unité (optionnel)'), findsOneWidget);
    await tapText(tester, 'Aucune unité spécifique');
    expect(find.text('Sélectionner une unité'), findsOneWidget);
    expect(find.text('LOT-49335'), findsOneWidget);
    await tester.tap(find.text('LOT-49335'));
    await tester.pumpAndSettle();
    expect(find.text('LOT-49335'), findsOneWidget);
  });

  testWidgets('lots illisibles : message sous le champ', (tester) async {
    final server = HousekeepingApi()..script['GET /units'] = [networkFailure()];
    await _open(tester, server: server);
    await _pickProperty(tester);
    expect(find.text('Lots indisponibles. Réessayez.'), findsOneWidget);
  });

  testWidgets('création complète : corps envoyé et retour à la liste', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await _pickProperty(tester);
    await tapText(tester, 'Aucune unité spécifique');
    await tester.tap(find.text('LOT-49335'));
    await tester.pumpAndSettle();
    await _pickChoice(tester, 'Type', 'Profond');
    await tapText(tester, 'Urgente');
    await _pickDay(tester, 'Date planifiée', DateTime(2026, 12, 24));
    await tapText(tester, 'Non assigné');
    await tester.tap(find.text('Esther Sossoukpé'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ajouter un élément'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText).first, 'Aérer la pièce');
    await tester.enterText(find.byType(EditableText).last, 'Clés à la loge');
    await tester.pumpAndSettle();
    app.api.calls.clear();
    await tapText(tester, 'Créer la tâche');
    final post = callsOf(app, 'POST').single;
    expect(post.path, '$housekeeping/tasks');
    final body = _body(app);
    expect(body['property_id'], '01a1ef81-4fa7-73e7-83f2-ee41e69f4bee');
    expect(body['unit_id'], '01a24d16-88eb-73a3-a01e-8c727acc2c23');
    expect(body['cleaning_type'], 'deep');
    expect(body['priority'], 'urgent');
    expect(body['scheduled_on'], '2026-12-24');
    expect(body['assignee_user_id'], colleagueUserId);
    expect(body['items'], ['Aérer la pièce']);
    expect(body['notes'], 'Clés à la loge');
    expect(body['client_id'], isNotEmpty);
    expect(find.text('Tâche créée avec succès'), findsOneWidget);
    expect(app.router.current.name, menageRoute);
  });

  testWidgets('élément de checklist retiré : absent du corps', (tester) async {
    final (app, _) = await _open(tester);
    await _pickProperty(tester);
    await tester.tap(find.byTooltip('Ajouter un élément'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText).first, 'À retirer');
    await tester.tap(find.byTooltip('Retirer l’élément 1'));
    await tester.pumpAndSettle();
    expect(find.text('Élément 1'), findsNothing);
    await tapText(tester, 'Créer la tâche');
    expect(_body(app).containsKey('items'), isFalse);
  });

  testWidgets('seuls les membres actifs hors comptable sont proposés', (
    tester,
  ) async {
    await _open(tester);
    await tapText(tester, 'Non assigné');
    expect(find.text('Esther Sossoukpé'), findsOneWidget);
    expect(find.text('Agence Test'), findsOneWidget);
    expect(find.text('Samson Kadja'), findsNothing);
  });

  testWidgets('refus du serveur : message en rouge, formulaire conservé', (
    tester,
  ) async {
    final server = HousekeepingApi()
      ..script['POST /housekeeping/tasks'] = [
        apiProblem('agency/housekeeping/problem_assignee_invalid', status: 422),
      ];
    final (app, _) = await _open(tester, server: server);
    await _pickProperty(tester);
    await tapText(tester, 'Créer la tâche');
    expect(
      find.text(
        'Le responsable doit être un membre actif de votre organisation, hors comptable.',
      ),
      findsOneWidget,
    );
    expect(app.router.current.name, formRoute);
    expect(find.text('Tâche créée avec succès'), findsNothing);
  });

  testWidgets(
    '« Refaire » : bien, lot, type et responsable repris, annulable',
    (tester) async {
      final (app, _) = await _open(tester);
      await tapText(tester, 'Refaire');
      expect(find.text('Repris de la dernière tâche.'), findsOneWidget);
      expect(find.text('Hôtel du Parc · Lyon'), findsOneWidget);
      expect(find.text('Esther Sossoukpé'), findsOneWidget);
      expect(
        app.api.calls.any(
          (c) => c.path == '$housekeeping/tasks' && c.query?['per_page'] == 1,
        ),
        isTrue,
      );
      await tapText(tester, 'Annuler');
      expect(find.text('Repris de la dernière tâche.'), findsNothing);
      expect(find.text('Sélectionner une propriété'), findsOneWidget);
    },
  );

  testWidgets('« Refaire » sans tâche précédente : message d’erreur', (
    tester,
  ) async {
    final server = HousekeepingApi()
      ..script['GET /housekeeping/tasks?per_page=1'] = [
        apiFixture('agency/housekeeping/tasks_empty'),
      ];
    await _open(tester, server: server);
    await tapText(tester, 'Refaire');
    expect(find.text('Aucune tâche à reprendre.'), findsOneWidget);
    expect(find.text('Sélectionner une propriété'), findsOneWidget);
  });

  testWidgets('choix illisibles : Chargement impossible puis Réessayer', (
    tester,
  ) async {
    final server = HousekeepingApi()
      ..script['GET /members'] = [networkFailure()];
    await _open(tester, server: server);
    expect(find.text('Chargement impossible'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Sélectionner une propriété'), findsOneWidget);
  });

  testWidgets('aucun bien : la liste de choix est vide, sans erreur', (
    tester,
  ) async {
    final server = HousekeepingApi()
      ..script['GET /properties'] = [
        {
          'data': <Object?>[],
          'meta': {'has_more': false, 'next_cursor': null},
        },
      ];
    await _open(tester, server: server);
    await tapText(tester, 'Sélectionner une propriété');
    expect(find.text('Sélectionner une propriété'), findsWidgets);
    expect(find.text('Résidence Roy · Lyon'), findsNothing);
    expect(find.byType(PlancheCard), findsNothing);
  });

  for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (320.0, 2.0)]) {
    testWidgets('${width.toInt()} px, texte ×$scale : aucun débordement', (
      tester,
    ) async {
      await _open(tester, size: Size(width, 3200), textScale: scale);
      await _pickProperty(tester);
      await tester.tap(find.byTooltip('Ajouter un élément'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Refaire');
      expect(find.text('Créer la tâche'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
