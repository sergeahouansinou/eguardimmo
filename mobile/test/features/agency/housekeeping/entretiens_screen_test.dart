import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/shared/planche/planche.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'housekeeping_harness.dart';

Future<void> _tab(WidgetTester tester, String label) async {
  await tester.tap(find.text(label).first);
  await tester.pumpAndSettle();
}

void main() {
  group('onglet Tâches', () {
    testWidgets('tâches chargées avec recherche et priorité', (tester) async {
      await openHousekeeping(tester, entretiensRoute);
      expect(find.text('Entretiens'), findsWidgets);
      expect(find.text('Logement, assigné, référence…'), findsOneWidget);
      for (final text in ['HK-3FA201', 'HK-3FA202', 'HK-3FA203', 'HK-3FA204']) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(find.text('Haute'), findsWidgets);
    });

    testWidgets('recherche : filtre localement, sans nouvelle requête', (
      tester,
    ) async {
      final (app, _) = await openHousekeeping(tester, entretiensRoute);
      app.api.calls.clear();
      await tester.enterText(find.byType(EditableText), 'esther');
      await tester.pumpAndSettle();
      expect(find.text('HK-3FA201'), findsOneWidget);
      expect(find.text('HK-3FA202'), findsNothing);
      expect(app.api.calls, isEmpty);
    });

    testWidgets('recherche sans résultat : message centré, sans cadre', (
      tester,
    ) async {
      await openHousekeeping(tester, entretiensRoute);
      await tester.enterText(find.byType(EditableText), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('Aucune tâche trouvée'), findsOneWidget);
      expect(
        find.text('Changez de filtre ou planifiez un entretien.'),
        findsOneWidget,
      );
      expect(find.byType(PlancheCard), findsNothing);
    });

    testWidgets('filtre de statut : relit avec le statut', (tester) async {
      final (app, _) = await openHousekeeping(tester, entretiensRoute);
      app.api.calls.clear();
      await tester.tap(find.byTooltip('Filtrer par statut'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('En cours').last);
      await tester.pumpAndSettle();
      final tasks = app.api.calls.singleWhere(
        (c) => c.path == '$housekeeping/tasks',
      );
      expect(tasks.query!['status'], 'in_progress');
      expect(find.text('HK-3FA202'), findsOneWidget);
      expect(find.text('HK-3FA201'), findsNothing);
    });

    testWidgets('aucune tâche du serveur : message centré', (tester) async {
      final server = HousekeepingApi()
        ..script['GET /housekeeping/tasks'] = [
          apiFixture('agency/housekeeping/tasks_empty'),
        ];
      await openHousekeeping(tester, entretiensRoute, server: server);
      expect(find.text('Aucune tâche trouvée'), findsOneWidget);
    });

    testWidgets('lecture en échec : Réessayer', (tester) async {
      final server = HousekeepingApi()
        ..script['GET /housekeeping/rooms'] = [networkFailure()];
      await openHousekeeping(tester, entretiensRoute, server: server);
      expect(find.text('Chargement impossible'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('HK-3FA201'), findsOneWidget);
    });

    testWidgets('toucher une tâche ouvre sa fiche', (tester) async {
      final (app, _) = await openHousekeeping(tester, entretiensRoute);
      await tester.tap(find.text('HK-3FA203'));
      await tester.pumpAndSettle();
      expect(app.router.current.name, taskRoute);
      expect(
        (app.router.current.arguments! as ResourceArgs).id,
        completedTaskId,
      );
    });

    testWidgets('« + » ouvre le formulaire, auto-assignation envoie le POST', (
      tester,
    ) async {
      final (app, _) = await openHousekeeping(tester, entretiensRoute);
      await tester.tap(find.byTooltip('Auto-assigner les tâches'));
      await tester.pumpAndSettle();
      expect(
        callsOf(app, 'POST').single.path,
        '$housekeeping/tasks/auto-assign',
      );
      expect(find.text('Tâches auto-assignées'), findsOneWidget);
      await tester.tap(find.byTooltip('Nouvelle tâche d’entretien'));
      await tester.pumpAndSettle();
      expect(app.router.current.name, formRoute);
    });

    testWidgets('comptable : lecture seule', (tester) async {
      final server = HousekeepingApi()..roles = 'agency/roles_accountant';
      await openHousekeeping(tester, entretiensRoute, server: server);
      expect(find.text('HK-3FA201'), findsOneWidget);
      expect(find.byTooltip('Nouvelle tâche d’entretien'), findsNothing);
      expect(find.byTooltip('Auto-assigner les tâches'), findsNothing);
    });
  });

  group('autres onglets', () {
    testWidgets('chambres : groupes par condition, sans recherche', (
      tester,
    ) async {
      await openHousekeeping(tester, entretiensRoute);
      await _tab(tester, 'Chambres');
      expect(find.text('Chambre 2'), findsWidgets);
      expect(find.text('Fuite au robinet signalée'), findsOneWidget);
      expect(find.text('Aucun nettoyage prévu'), findsWidgets);
      expect(find.text('Logement, assigné, référence…'), findsNothing);
      expect(find.byTooltip('Nouvelle tâche d’entretien'), findsNothing);
    });

    testWidgets('stats : taux, progression et répartition', (tester) async {
      await openHousekeeping(tester, entretiensRoute);
      await _tab(tester, 'Stats');
      for (final text in [
        'Taux de complétion',
        '50 %',
        'Progression du jour',
        '2 / 4 tâches',
      ]) {
        expect(find.text(text), findsWidgets, reason: text);
      }
    });
  });

  for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (320.0, 2.0)]) {
    testWidgets('${width.toInt()} px, texte ×$scale : aucun débordement', (
      tester,
    ) async {
      await openHousekeeping(
        tester,
        entretiensRoute,
        size: Size(width, 1600),
        textScale: scale,
      );
      for (final tab in ['Chambres', 'Stats', 'Tâches']) {
        await _tab(tester, tab);
        expect(tester.takeException(), isNull, reason: tab);
      }
    });
  }
}
