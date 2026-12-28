import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/sebook/models/place.dart';
import 'package:eguardimmo/features/sebook/viewmodels/explore_viewmodel.dart';
import 'package:eguardimmo/features/sebook/widgets/home/home_filter_button.dart';
import 'package:eguardimmo/features/sebook/widgets/home/home_filters_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/harness.dart';

Object? _market(RecordedCall call) {
  if (call.path == '/marketplace/listings') {
    return Fixtures.listingsPage(
      call.query?.containsKey('kind') ?? false ? [] : [Fixtures.listing()],
    );
  }
  if (call.path == '/marketplace/listings/count') return {'data': 0};
  return null;
}

void main() {
  testWidgets('l’icône ouvre la feuille de filtres existante', (tester) async {
    await pumpApp(tester, handler: _market, location: RouteName.listings);
    expect(
      tester.widget<HomeFilterButton>(find.byType(HomeFilterButton)).count,
      0,
    );
    await tester.tap(find.bySemanticsLabel('Filtrer les annonces'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeFiltersSheet), findsOneWidget);
  });

  testWidgets('filtre actif signalé, réinitialisable depuis l’état vide', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      handler: _market,
      location: RouteName.listings,
    );
    await tester.tap(find.byTooltip('Durée'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Longue durée').last);
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel('Filtrer les annonces, 1 actif'),
      findsOneWidget,
    );
    expect(find.text('Aucune annonce'), findsOneWidget);

    await tester.tap(find.text('Réinitialiser les filtres'));
    await tester.pumpAndSettle();
    expect(
      app.api.calls.where((c) => c.path == '/marketplace/listings').last.query,
      isNot(contains('kind')),
    );
    expect(find.bySemanticsLabel('Filtrer les annonces'), findsOneWidget);
    expect(find.text('Aucune annonce'), findsNothing);
  });

  testWidgets('réinitialiser depuis Annonces vide la recherche de l’accueil', (
    tester,
  ) async {
    final app = await pumpApp(tester, handler: _market);
    final explore = Provider.of<ExploreViewModel>(
      tester.element(find.byType(MaterialApp)),
      listen: false,
    );
    await explore.selectPlace(Place.fromJson(Fixtures.place()));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Lyon'), findsOneWidget);

    app.router.go(RouteName.listings);
    await tester.pumpAndSettle();
    await explore.clearFilters();
    app.router.go(RouteName.explore);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Lyon'), findsNothing);
  });
}
