import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/agency_public_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/harness.dart';

const _tall = Size(390, 1400);
const _agencies = '/marketplace/agencies';

FakeHandler _handler({
  List<Map<String, Object?>>? cards,
  Object? Function(RecordedCall call)? onList,
  List<Map<String, Object?>>? zones,
}) {
  return (call) {
    if (call.path == _agencies) {
      return onList?.call(call) ??
          AgencyPublicFixtures.cards(
            cards ??
                [
                  AgencyPublicFixtures.card(),
                  AgencyPublicFixtures.card(
                    ref: AgencyPublicFixtures.otherRef,
                    name: 'Atlas Gestion',
                    address: '4 quai Saint-Antoine, Villeurbanne',
                    listings: 1,
                    hasPhone: false,
                    hasEmail: false,
                  ),
                ],
          );
    }
    if (call.path == '/marketplace/agency-zones') {
      return AgencyPublicFixtures.zones(
        zones ??
            [
              AgencyPublicFixtures.zone(),
              AgencyPublicFixtures.zone(
                slug: 'villeurbanne',
                name: 'Villeurbanne',
                count: 1,
              ),
            ],
      );
    }
    return null;
  };
}

List<RecordedCall> _lists(Harness app) =>
    app.api.calls.where((call) => call.path == _agencies).toList();

void main() {
  testWidgets('liste : nom, adresse, contacts réels et nombre d’annonces', (
    tester,
  ) async {
    await pumpApp(
      tester,
      handler: _handler(),
      location: RouteName.agencies,
      size: _tall,
    );
    expect(find.text('Nos agences'), findsOneWidget);
    expect(find.text('2 agences'), findsOneWidget);
    expect(find.text('Agence Rhône Immo'), findsOneWidget);
    expect(find.text('12 rue des Lilas, Lyon'), findsOneWidget);
    expect(find.text('3 annonces'), findsOneWidget);
    expect(find.text('1 annonce'), findsOneWidget);
    expect(find.text('Toute zone'), findsOneWidget);
    expect(find.text('Rechercher par nom…'), findsOneWidget);
  });

  testWidgets('la recherche interroge le serveur après une pause de saisie', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      handler: _handler(),
      location: RouteName.agencies,
      size: _tall,
    );
    await tester.enterText(find.byType(TextField), 'at');
    await tester.pump(const Duration(milliseconds: 100));
    expect(_lists(app), hasLength(1));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(_lists(app).last.query, containsPair('q', 'at'));
  });

  testWidgets('un seul caractère n’est pas envoyé au serveur', (tester) async {
    final app = await pumpApp(
      tester,
      handler: _handler(),
      location: RouteName.agencies,
      size: _tall,
    );
    await tester.enterText(find.byType(TextField), 'a');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(_lists(app), hasLength(1));
  });

  testWidgets('la zone se choisit dans une feuille avec recherche', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      handler: _handler(),
      location: RouteName.agencies,
      size: _tall,
    );
    await tester.tap(find.bySemanticsLabel('Zone : Toute zone'));
    await tester.pumpAndSettle();
    expect(find.text('Zone'), findsOneWidget);
    expect(find.text('Toutes'), findsOneWidget);
    expect(find.text('Rechercher une zone'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'VILLEURB');
    await tester.pumpAndSettle();
    expect(find.text('Lyon'), findsNothing);
    await tester.tap(find.text('Villeurbanne'));
    await tester.pumpAndSettle();

    expect(find.text('Zone'), findsNothing);
    expect(find.bySemanticsLabel('Zone : Villeurbanne'), findsOneWidget);
    expect(_lists(app).last.query, containsPair('zone', 'villeurbanne'));
  });

  testWidgets('la feuille de zone affiche huit lignes puis « Afficher plus »', (
    tester,
  ) async {
    final zones = [
      for (var i = 1; i <= 10; i++)
        AgencyPublicFixtures.zone(slug: 'zone-$i', name: 'Zone numéro $i'),
    ];
    await pumpApp(
      tester,
      handler: _handler(zones: zones),
      location: RouteName.agencies,
      size: _tall,
    );
    await tester.tap(find.bySemanticsLabel('Zone : Toute zone'));
    await tester.pumpAndSettle();
    expect(find.text('Zone numéro 7'), findsOneWidget);
    expect(find.text('Zone numéro 9'), findsNothing);
    await tester.tap(find.text('Afficher plus'));
    await tester.pumpAndSettle();
    expect(find.text('Zone numéro 10'), findsOneWidget);
    expect(find.text('Afficher plus'), findsNothing);
  });

  testWidgets('aucune zone ne correspond : « Aucun résultat »', (tester) async {
    await pumpApp(
      tester,
      handler: _handler(),
      location: RouteName.agencies,
      size: _tall,
    );
    await tester.tap(find.bySemanticsLabel('Zone : Toute zone'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('Aucun résultat'), findsOneWidget);
  });

  testWidgets('aucune agence : message vide et réinitialisation', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      handler: _handler(cards: []),
      location: RouteName.agencies,
      size: _tall,
    );
    expect(find.text('Aucune agence trouvée'), findsOneWidget);
    expect(
      find.text('Modifiez votre recherche ou la zone choisie.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Réinitialiser les filtres'));
    await tester.pumpAndSettle();
    expect(_lists(app), hasLength(2));
  });

  testWidgets('échec du chargement : message et reprise', (tester) async {
    var failing = true;
    final app = await pumpApp(
      tester,
      handler: _handler(
        onList: (_) => failing
            ? problem(500, 'server_error', 'Service indisponible.')
            : AgencyPublicFixtures.cards([AgencyPublicFixtures.card()]),
      ),
      location: RouteName.agencies,
      size: _tall,
    );
    expect(find.text('Réessayer'), findsOneWidget);
    failing = false;
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Agence Rhône Immo'), findsOneWidget);
    expect(_lists(app), isNotEmpty);
  });

  testWidgets('« Afficher plus » charge la page suivante', (tester) async {
    final app = await pumpApp(
      tester,
      handler: _handler(
        onList: (call) => call.query?['after'] == 'curseur-2'
            ? AgencyPublicFixtures.cards([
                AgencyPublicFixtures.card(
                  ref: AgencyPublicFixtures.otherRef,
                  name: 'Atlas Gestion',
                ),
              ])
            : AgencyPublicFixtures.cards([
                AgencyPublicFixtures.card(),
              ], next: 'curseur-2'),
      ),
      location: RouteName.agencies,
      size: _tall,
    );
    expect(find.text('1+ agences'), findsOneWidget);
    await tester.tap(find.text('Afficher plus'));
    await tester.pumpAndSettle();
    expect(find.text('Atlas Gestion'), findsOneWidget);
    expect(find.text('2 agences'), findsOneWidget);
    expect(_lists(app).last.query, containsPair('after', 'curseur-2'));
  });

  testWidgets('toucher une agence ouvre sa fiche', (tester) async {
    final app = await pumpApp(
      tester,
      handler: (call) =>
          _handler()(call) ??
          (call.path == '$_agencies/${AgencyPublicFixtures.ref}'
              ? AgencyPublicFixtures.detail()
              : call.path == '$_agencies/${AgencyPublicFixtures.ref}/listings'
              ? Fixtures.listingsPage([])
              : null),
      location: RouteName.agencies,
      size: _tall,
    );
    await tester.tap(find.text('Agence Rhône Immo'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.agency);
  });

  testWidgets('aucun débordement à 320 px et texte à 200 %', (tester) async {
    await pumpApp(
      tester,
      handler: _handler(),
      location: RouteName.agencies,
      size: const Size(320, 1400),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Agence Rhône Immo'), findsOneWidget);
  });
}
