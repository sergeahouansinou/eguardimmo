import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/maintenance/maintenance_route_names.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'maintenance_board_api.dart';

Future<void> _open(
  WidgetTester tester, {
  MaintenanceBoardApi? server,
  Size size = const Size(390, 1600),
  double textScale = 1,
}) async {
  await openMaintenance(
    tester,
    RouteName.agencyMaintenanceHome,
    server: server,
    size: size,
    textScale: textScale,
  );
}

void main() {
  testWidgets('chargé : chiffres du serveur, onglets et journal', (
    tester,
  ) async {
    final (app, _) = await openMaintenance(
      tester,
      RouteName.agencyMaintenanceHome,
    );
    for (final text in [
      'Maintenance',
      'Équipements',
      'Opérationnels',
      'À maintenir',
      'Plans en retard',
      'Interventions ce mois',
      'Durée moyenne',
      'Journal',
      'Plans',
      'Entretien annuel de la chaudière',
      'Panne de chaudière',
      'Prise électrique du salon',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }
    expect(find.text('—'), findsOneWidget);
    expect(
      app.api.calls.any(
        (call) =>
            call.path.endsWith('/interventions') &&
            call.query?['per_page'] == 100 &&
            !call.query!.containsKey('tab'),
      ),
      isTrue,
    );
    expect(find.byTooltip('Ajouter à la maintenance'), findsOneWidget);
    expect(
      find.byTooltip('Générer les interventions planifiées'),
      findsOneWidget,
    );
  });

  testWidgets('onglets : équipements puis plans', (tester) async {
    await _open(tester);
    await tapAt(tester, find.text('Équipements').last);
    expect(find.text('Chaudière Saunier Duval'), findsOneWidget);
    expect(find.text('Interphone du hall'), findsOneWidget);
    await tapAt(tester, find.text('Plans'));
    expect(find.text('Contrôle de la VMC'), findsOneWidget);
    expect(find.text('Détartrage du ballon'), findsOneWidget);
  });

  testWidgets('filtre de statut : le journal ne garde que les en cours', (
    tester,
  ) async {
    await _open(tester);
    await tapAt(tester, find.byTooltip('Filtrer par statut'));
    await tapAt(tester, find.text('En cours').last);
    expect(find.text('Panne de chaudière'), findsOneWidget);
    expect(find.text('Prise électrique du salon'), findsNothing);
  });

  testWidgets('filtre sans résultat : message centré', (tester) async {
    await _open(tester);
    await tapAt(tester, find.byTooltip('Filtrer par statut'));
    await tapAt(tester, find.text('Clôturées'));
    expect(find.text('Aucune intervention trouvée'), findsOneWidget);
    expect(
      find.text('Changez de filtre ou ajoutez un élément.'),
      findsOneWidget,
    );
  });

  testWidgets('lecture en échec : message puis Réessayer', (tester) async {
    final server = MaintenanceBoardApi()
      ..script['GET /maintenance/overview'] = [networkFailure()];
    await _open(tester, server: server);
    expect(find.text('Chargement impossible'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Durée moyenne'), findsOneWidget);
  });

  testWidgets('toucher une intervention ouvre sa fiche', (tester) async {
    final (app, _) = await openMaintenance(
      tester,
      RouteName.agencyMaintenanceHome,
    );
    await tapAt(tester, find.text('Panne de chaudière'));
    expect(app.router.current.name, MaintenanceRoutes.journalDetail);
    expect(find.text('INT-2026-0002'), findsWidgets);
  });

  testWidgets('générer : écriture, toast et rechargement', (tester) async {
    final (app, _) = await openMaintenance(
      tester,
      RouteName.agencyMaintenanceHome,
    );
    app.api.calls.clear();
    await tapAt(tester, find.byTooltip('Générer les interventions planifiées'));
    final post = writes(app).single;
    expect(post.method, 'POST');
    expect(post.path, endsWith('/maintenance-plans/generate'));
    expect(find.text('Interventions planifiées générées'), findsOneWidget);
    expect(
      app.api.calls.where((c) => c.path.endsWith('/maintenance/overview')),
      isNotEmpty,
    );
  });

  testWidgets('rien à générer : message dédié', (tester) async {
    final server = MaintenanceBoardApi()
      ..script['POST /maintenance-plans/generate'] = [
        {
          'data': {'generated': 0, 'interventions': <String>[]},
        },
      ];
    await openMaintenance(
      tester,
      RouteName.agencyMaintenanceHome,
      server: server,
    );
    await tapAt(tester, find.byTooltip('Générer les interventions planifiées'));
    expect(find.text('Aucune intervention à générer'), findsOneWidget);
  });

  testWidgets('refus de génération : message du serveur', (tester) async {
    final server = MaintenanceBoardApi()
      ..script['POST /maintenance-plans/generate'] = [
        apiProblem('agency/maintenance/problem_validation', status: 422),
      ];
    await openMaintenance(
      tester,
      RouteName.agencyMaintenanceHome,
      server: server,
    );
    await tapAt(tester, find.byTooltip('Générer les interventions planifiées'));
    expect(find.text('Interventions planifiées générées'), findsNothing);
    expect(
      find.text('Le champ nom doit contenir au moins 2 caractères.'),
      findsOneWidget,
    );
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
      expect(tester.takeException(), isNull);
      await tapAt(tester, find.text('Équipements').last);
      expect(tester.takeException(), isNull);
      await tapAt(tester, find.text('Plans'));
      expect(tester.takeException(), isNull);
    });
  }
}
