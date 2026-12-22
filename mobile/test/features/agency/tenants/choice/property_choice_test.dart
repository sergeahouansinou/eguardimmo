import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/agency_tenant_tools_harness.dart';
import '../../../../helpers/api_fixtures.dart';

Finder _search() => find.byWidgetPredicate(
  (w) =>
      w is TextField &&
      w.decoration?.hintText == 'Rechercher un bien ou une ville…',
);

void main() {
  testWidgets('liste des biens, aide du dock et bouton inactif au départ', (
    tester,
  ) async {
    await openTools(tester, path: RouteName.agencyLeasePropertyChoice);
    expect(find.text('Choisir un bien'), findsWidgets);
    expect(find.text('Résidence Roy'), findsOneWidget);
    expect(find.text('Villa des Pins'), findsOneWidget);
    expect(
      find.text('Sélectionnez le bien à rattacher au bail'),
      findsOneWidget,
    );
    await tapLabel(tester, 'Choisir les unités');
    expect(topRoute(tester), RouteName.agencyLeasePropertyChoice);
  });

  testWidgets('sélection : dock mis à jour, retoucher désélectionne', (
    tester,
  ) async {
    await openTools(tester, path: RouteName.agencyLeasePropertyChoice);
    await tapLabel(tester, 'Villa des Pins');
    expect(find.textContaining('Villa des Pins ·'), findsOneWidget);
    expect(find.text('Sélectionnez le bien à rattacher au bail'), findsNothing);
    await tapLabel(tester, 'Villa des Pins');
    expect(
      find.text('Sélectionnez le bien à rattacher au bail'),
      findsOneWidget,
    );
  });

  testWidgets('bien choisi : Choisir les unités ouvre le choix des unités', (
    tester,
  ) async {
    await openTools(tester, path: RouteName.agencyLeasePropertyChoice);
    await tapLabel(tester, 'Résidence Roy');
    await tapLabel(tester, 'Choisir les unités');
    expect(topRoute(tester), RouteName.agencyLeaseUnitChoice);
  });

  testWidgets('recherche sans résultat : état vide', (tester) async {
    await openTools(tester, path: RouteName.agencyLeasePropertyChoice);
    await tester.enterText(_search(), 'zzzz');
    await tester.pumpAndSettle();
    expect(find.text('Aucun bien trouvé'), findsOneWidget);
    expect(
      find.text('Modifiez votre recherche ou le filtre de disponibilité.'),
      findsOneWidget,
    );
  });

  testWidgets('recherche insensible à la casse sur le titre ou la ville', (
    tester,
  ) async {
    await openTools(tester, path: RouteName.agencyLeasePropertyChoice);
    await tester.enterText(_search(), 'VILLA');
    await tester.pumpAndSettle();
    expect(find.text('Villa des Pins'), findsOneWidget);
    expect(find.text('Résidence Roy'), findsNothing);
  });

  testWidgets('échec de chargement : message et reprise', (tester) async {
    final server = ToolsApi();
    server.script['GET /properties'] = [
      apiProblem('agency/problem_role_forbidden', status: 403),
    ];
    await openTools(
      tester,
      path: RouteName.agencyLeasePropertyChoice,
      server: server,
    );
    expect(find.text('Réessayer'), findsOneWidget);
    await tapLabel(tester, 'Réessayer');
    expect(find.text('Résidence Roy'), findsOneWidget);
  });

  for (final (width, scale) in [(320.0, 1.0), (375.0, 1.0), (320.0, 2.0)]) {
    testWidgets('aucun débordement à ${width.toInt()} px, texte x$scale', (
      tester,
    ) async {
      await openTools(
        tester,
        path: RouteName.agencyLeasePropertyChoice,
        size: Size(width, 700),
        textScale: scale,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
