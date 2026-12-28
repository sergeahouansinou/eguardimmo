import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/forms/select_field.dart';
import 'package:eguardimmo/features/agency/planning/models/agenda_entry.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import 'planning_api.dart';
import 'planning_harness.dart';

void main() {
  testWidgets(
    'semaine : événements, visites et tâche fusionnés avec conflits',
    (tester) async {
      await openPlanning(tester, RouteName.agencyPlanningHome);
      expect(find.text('Agenda'), findsOneWidget);
      expect(find.text('21 au 27 déc. 2026'), findsOneWidget);
      expect(find.text('[TEST] Rendez-vous mobile'), findsOneWidget);
      expect(find.text('[TEST] Echeance journee'), findsOneWidget);
      expect(find.text('[TEST] Tache mobile'), findsOneWidget);
      expect(
        find.text('3 conflits repérés sur cette période.'),
        findsOneWidget,
      );
      expect(find.text('Conflit'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('la visite annulée n’apparaît pas', (tester) async {
    await openPlanning(tester, RouteName.agencyPlanningHome);
    expect(find.textContaining('Robinet'), findsOneWidget);
    expect(find.textContaining('Électricité Dossou'), findsNothing);
  });

  testWidgets('onglet Jour : un jour sans rien affiche l’état vide', (
    tester,
  ) async {
    await openPlanning(tester, RouteName.agencyPlanningHome);
    await tapText(tester, 'Jour');
    expect(find.text('Lundi 21 décembre 2026'), findsOneWidget);
    expect(find.text('Rien de prévu sur cette période'), findsOneWidget);
  });

  testWidgets('période suivante puis retour à aujourd’hui', (tester) async {
    await openPlanning(tester, RouteName.agencyPlanningHome);
    await tester.tap(find.byTooltip('Période suivante (semaine)'));
    await tester.pumpAndSettle();
    expect(find.text('28 déc. 2026 au 3 janv. 2027'), findsOneWidget);
    await tapText(tester, 'Revenir à aujourd’hui');
    expect(find.text('21 au 27 déc. 2026'), findsOneWidget);
  });

  testWidgets('calque Visites : seules les visites restent', (tester) async {
    await openPlanning(tester, RouteName.agencyPlanningHome);
    await tester.tap(find.byTooltip('Filtrer l’agenda'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SelectField<AgendaLayer>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Visites').last);
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text('[TEST] Rendez-vous mobile'), findsNothing);
    expect(find.text('[TEST] Tache mobile'), findsNothing);
    expect(find.textContaining('Robinet'), findsOneWidget);
  });

  testWidgets('« Pourquoi ? » documente les règles de conflit', (tester) async {
    await openPlanning(tester, RouteName.agencyPlanningHome);
    await tapText(tester, 'Pourquoi ?');
    expect(find.text('Conflits repérés'), findsOneWidget);
    expect(find.textContaining('18 h'), findsWidgets);
  });

  testWidgets('toucher une tâche ouvre sa fiche', (tester) async {
    final (app, _) = await openPlanning(tester, RouteName.agencyPlanningHome);
    await tapText(tester, '[TEST] Tache mobile');
    expect(app.router.current.name, RouteName.agencyTask);
  });

  testWidgets('toucher un événement ouvre sa fiche', (tester) async {
    final (app, _) = await openPlanning(tester, RouteName.agencyPlanningHome);
    await tapText(tester, '[TEST] Rendez-vous mobile');
    expect(app.router.current.name, RouteName.agencyPlanningEvent);
  });

  testWidgets('toucher une visite ouvre l’onglet Visites de l’intervention', (
    tester,
  ) async {
    final (app, _) = await openPlanning(tester, RouteName.agencyPlanningHome);
    await tapText(tester, 'Robinet qui goutte');
    expect(app.router.current.name, RouteName.agencyIntervention);
    final args = app.router.current.arguments! as ResourceArgs;
    expect(args.tab, 2);
    expect(args.id, isNotEmpty);
  });

  testWidgets('erreur serveur : message et bouton Réessayer', (tester) async {
    final server = PlanningApi()
      ..script['GET /interventions'] = [
        problem(
          503,
          'service_unavailable',
          'Service momentanément indisponible.',
        ),
      ];
    await openPlanning(tester, RouteName.agencyPlanningHome, server: server);
    expect(find.text('Service momentanément indisponible.'), findsOneWidget);
    await tapText(tester, 'Réessayer');
    expect(find.text('[TEST] Rendez-vous mobile'), findsOneWidget);
  });

  testWidgets('320 px à échelle 2 : aucun débordement', (tester) async {
    await openPlanning(
      tester,
      RouteName.agencyPlanningHome,
      size: const Size(320, 900),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
  });
}
