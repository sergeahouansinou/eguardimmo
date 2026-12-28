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

Future<void> _pickStatus(WidgetTester tester, String label) async {
  await tester.tap(find.byTooltip('Filtrer par statut'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  group('onglet Tâches', () {
    testWidgets('tâches chargées : référence, statut, lot, responsable', (
      tester,
    ) async {
      await openHousekeeping(tester, menageRoute);
      expect(find.text('Ménage'), findsWidgets);
      for (final tab in ['Tâches', 'Chambres', 'Stats']) {
        expect(find.text(tab), findsWidgets, reason: tab);
      }
      for (final text in [
        'HK-3FA201',
        'HK-3FA202',
        'En attente',
        'En cours',
        'Chambre 2',
        'Esther Sossoukpé',
      ]) {
        expect(find.text(text), findsWidgets, reason: text);
      }
    });

    testWidgets('filtre de statut : relit avec le statut', (tester) async {
      final (app, _) = await openHousekeeping(tester, menageRoute);
      app.api.calls.clear();
      await _pickStatus(tester, 'Terminé');
      final tasks = app.api.calls.singleWhere(
        (c) => c.path == '$housekeeping/tasks',
      );
      expect(tasks.query!['status'], 'completed');
      expect(find.text('HK-3FA203'), findsOneWidget);
      expect(find.text('HK-3FA201'), findsNothing);
    });

    testWidgets('aucune tâche : message centré, sans cadre', (tester) async {
      final server = HousekeepingApi()
        ..script['GET /housekeeping/tasks'] = [
          apiFixture('agency/housekeeping/tasks_empty'),
        ];
      await openHousekeeping(tester, menageRoute, server: server);
      expect(find.text('Aucune tâche trouvée'), findsOneWidget);
      expect(find.text('Choisissez un autre statut.'), findsOneWidget);
      expect(find.byType(PlancheCard), findsNothing);
    });

    testWidgets('lecture en échec : message puis Réessayer', (tester) async {
      final server = HousekeepingApi()
        ..script['GET /housekeeping/stats'] = [networkFailure()];
      await openHousekeeping(tester, menageRoute, server: server);
      expect(find.text('Chargement impossible'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('HK-3FA201'), findsOneWidget);
    });

    testWidgets('toucher une tâche ouvre sa fiche', (tester) async {
      final (app, _) = await openHousekeeping(tester, menageRoute);
      await tester.tap(find.text('HK-3FA202'));
      await tester.pumpAndSettle();
      expect(app.router.current.name, taskRoute);
      expect(
        (app.router.current.arguments! as ResourceArgs).id,
        inProgressTaskId,
      );
    });

    testWidgets('« + » ouvre le formulaire', (tester) async {
      final (app, _) = await openHousekeeping(tester, menageRoute);
      await tester.tap(find.byTooltip('Nouvelle tâche de ménage'));
      await tester.pumpAndSettle();
      expect(app.router.current.name, formRoute);
    });

    testWidgets('auto-assigner : POST puis message du nombre assigné', (
      tester,
    ) async {
      final (app, _) = await openHousekeeping(tester, menageRoute);
      app.api.calls.clear();
      await tester.tap(find.byTooltip('Auto-assigner les tâches'));
      await tester.pumpAndSettle();
      expect(
        callsOf(app, 'POST').single.path,
        '$housekeeping/tasks/auto-assign',
      );
      expect(find.text('Tâches auto-assignées'), findsOneWidget);
      expect(callsOf(app, 'GET'), isNotEmpty);
    });

    testWidgets('auto-assigner sans tâche à assigner : message dédié', (
      tester,
    ) async {
      final server = HousekeepingApi()
        ..script['POST /housekeeping/tasks/auto-assign'] = [
          apiFixture('agency/housekeeping/auto_assign_none'),
        ];
      await openHousekeeping(tester, menageRoute, server: server);
      await tester.tap(find.byTooltip('Auto-assigner les tâches'));
      await tester.pumpAndSettle();
      expect(find.text('Aucune tâche à assigner'), findsOneWidget);
    });

    testWidgets('auto-assignation refusée : message en rouge', (tester) async {
      final server = HousekeepingApi()
        ..script['POST /housekeeping/tasks/auto-assign'] = [networkFailure()];
      await openHousekeeping(tester, menageRoute, server: server);
      await tester.tap(find.byTooltip('Auto-assigner les tâches'));
      await tester.pumpAndSettle();
      expect(find.text('Tâches auto-assignées'), findsNothing);
      expect(find.text('Aucune tâche à assigner'), findsNothing);
    });

    testWidgets('comptable : lecture seule, ni ajout ni auto-assignation', (
      tester,
    ) async {
      final server = HousekeepingApi()..roles = 'agency/roles_accountant';
      await openHousekeeping(tester, menageRoute, server: server);
      expect(find.text('HK-3FA201'), findsOneWidget);
      expect(find.byTooltip('Nouvelle tâche de ménage'), findsNothing);
      expect(find.byTooltip('Auto-assigner les tâches'), findsNothing);
    });
  });

  group('onglet Chambres', () {
    testWidgets('chambres groupées par condition avec compteurs', (
      tester,
    ) async {
      await openHousekeeping(tester, menageRoute);
      await _tab(tester, 'Chambres');
      expect(find.text('Chambre 2'), findsWidgets);
      expect(find.text('Chambre 7'), findsWidgets);
      expect(find.text('Fuite au robinet signalée'), findsOneWidget);
      expect(find.textContaining('Sale'), findsWidgets);
      expect(find.byTooltip('Nouvelle tâche de ménage'), findsNothing);
    });

    testWidgets('filtre par état : sélection puis retour à Toutes', (
      tester,
    ) async {
      await openHousekeeping(tester, menageRoute);
      await _tab(tester, 'Chambres');
      await tester.tap(find.byTooltip('Filtrer par état de chambre'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Propre').last);
      await tester.pumpAndSettle();
      expect(find.text('Chambre 5'), findsWidgets);
      expect(find.text('Chambre 2'), findsNothing);
      await tester.tap(find.byTooltip('Filtrer par état de chambre'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Toutes').last);
      await tester.pumpAndSettle();
      expect(find.text('Chambre 2'), findsWidgets);
    });

    testWidgets('aucune chambre : message centré', (tester) async {
      final server = HousekeepingApi()
        ..script['GET /housekeeping/rooms'] = [
          apiFixture('agency/housekeeping/rooms_empty'),
        ];
      await openHousekeeping(tester, menageRoute, server: server);
      await _tab(tester, 'Chambres');
      expect(find.text('Aucune chambre'), findsOneWidget);
      expect(find.byType(PlancheCard), findsNothing);
    });
  });

  group('onglet Stats', () {
    testWidgets('chiffres du jour, taux et répartition par type', (
      tester,
    ) async {
      await openHousekeeping(tester, menageRoute);
      await _tab(tester, 'Stats');
      for (final text in [
        'Taux complétion',
        '50 %',
        'Progression du jour',
        '2 / 4',
        'Tâches par type',
        '+1 vs veille',
        'Durée moy. : 50 min',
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
        menageRoute,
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
