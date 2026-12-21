import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/inspections/widgets/inspection_presentation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import 'inspections_api.dart';
import 'inspections_harness.dart';

void main() {
  testWidgets('liste les états des lieux du plus récent au plus ancien', (
    tester,
  ) async {
    final (app, _) = await openInspections(tester);
    expect(find.text('États des lieux'), findsOneWidget);
    expect(find.byType(InspectionCard), findsNWidgets(3));
    final dates = tester
        .widgetList<Text>(find.textContaining('· '))
        .map((t) => t.data)
        .whereType<String>()
        .where((t) => t.startsWith('Entrée') || t.startsWith('Sortie'))
        .toList();
    expect(dates, [
      'Entrée · 2 déc. 2026',
      'Entrée · 10 nov. 2026',
      'Sortie · 10 nov. 2026',
    ]);
    final read = app.api.calls.firstWhere(
      (c) => c.path.endsWith('/reporting/inspections'),
    );
    expect(read.query?['per_page'], 100);
  });

  testWidgets('distingue publié, brouillon, signé et non signé', (
    tester,
  ) async {
    await openInspections(tester);
    expect(find.text('Publié'), findsOneWidget);
    expect(find.text('Brouillon'), findsNWidgets(2));
    expect(find.text('2 signataires'), findsOneWidget);
    expect(find.text('Non signé'), findsNWidgets(2));
  });

  testWidgets('recherche par locataire puis par bail', (tester) async {
    await openInspections(tester);
    await tester.enterText(find.byType(TextField), 'garnier');
    await tester.pumpAndSettle();
    expect(find.byType(InspectionCard), findsOneWidget);
    expect(find.text('Émilie Garnier, Paul Garnier'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'BL-2026-87122');
    await tester.pumpAndSettle();
    expect(find.byType(InspectionCard), findsNWidgets(2));
    await tester.enterText(find.byType(TextField), 'introuvable');
    await tester.pumpAndSettle();
    expect(
      find.text('Aucun état des lieux ne correspond à ces critères.'),
      findsOneWidget,
    );
  });

  testWidgets('le mode compact est proposé et gardé', (tester) async {
    await openInspections(tester);
    await tapText(tester, 'Affichage');
    await tapText(tester, 'Compact');
    await tapText(tester, 'Terminé');
    expect(find.byType(InspectionCard), findsNothing);
    expect(find.textContaining('Sortie · Résidence Chevalier'), findsOneWidget);
  });

  testWidgets('filtre sur les brouillons depuis la feuille d’affichage', (
    tester,
  ) async {
    await openInspections(tester);
    await tapText(tester, 'Affichage');
    await tester.tap(find.text('Brouillons'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Terminé');
    expect(find.byType(InspectionCard), findsNWidgets(2));
    expect(find.text('Publié'), findsNothing);
  });

  testWidgets('une panne réseau est affichée avec un bouton Réessayer', (
    tester,
  ) async {
    final server = InspectionsApi()
      ..script['GET /reporting/inspections'] = [networkFailure()];
    await openInspections(tester, server: server);
    expect(find.text('Réessayer'), findsOneWidget);
    expect(find.byType(InspectionCard), findsNothing);
    await tapText(tester, 'Réessayer');
    expect(find.byType(InspectionCard), findsNWidgets(3));
  });

  testWidgets('une liste vide invite à créer le premier état des lieux', (
    tester,
  ) async {
    final server = InspectionsApi()
      ..rows = {
        'data': <Object?>[],
        'meta': {'page': 1, 'per_page': 100, 'total': 0, 'last_page': 1},
      };
    await openInspections(tester, server: server);
    expect(find.byType(InspectionCard), findsNothing);
    expect(find.text('Nouveau'), findsWidgets);
  });

  testWidgets('toucher une ligne ouvre sa fiche', (tester) async {
    final (app, _) = await openInspections(tester);
    await tester.tap(find.byType(InspectionCard).last);
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.agencyInspection);
    expect(find.text('Fiche'), findsOneWidget);
  });

  testWidgets('« Nouveau » ouvre la création', (tester) async {
    final (app, _) = await openInspections(tester);
    await tapText(tester, 'Nouveau');
    expect(app.router.current.name, RouteName.agencyInspectionNew);
  });

  testWidgets('320 px et texte agrandi : aucun débordement', (tester) async {
    await openInspections(tester, size: const Size(320, 3200), textScale: 1.6);
    expect(tester.takeException(), isNull);
    expect(find.byType(InspectionCard), findsNWidgets(3));
  });
}
