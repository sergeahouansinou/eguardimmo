import 'package:eguardimmo/core/routes/app_location.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/utils/formatters.dart';
import 'package:eguardimmo/features/sebook/widgets/home/home_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/harness.dart';
import '../../helpers/wheel.dart';

FakeHandler _handler({
  String kind = 'short_stay',
  Object? Function(RecordedCall)? visit,
}) {
  return (call) {
    if (call.path == '/marketplace/listings/k3m7q9x2v8nb') {
      return {
        'data': {...Fixtures.listingDetail(), 'kind': kind},
      };
    }
    if (call.path == '/marketplace/favorites') return Fixtures.page([]);
    if (call.path.endsWith('/visit-requests')) {
      return visit?.call(call) ?? Fixtures.visitRequest();
    }
    if (call.path.endsWith('/availability')) {
      return Fixtures.availability([('2027-03-10', '2027-03-14')]);
    }
    if (call.path.endsWith('/quote')) return Fixtures.quote();
    return null;
  };
}

void main() {
  const location = '/annonces/k3m7q9x2v8nb';

  testWidgets('fiche : titre, adresse, badges, repères et prix', (
    tester,
  ) async {
    await pumpApp(tester, handler: _handler(), location: location);

    expect(find.text('Studio lumineux, Presqu’île'), findsOneWidget);
    expect(find.text('Détails'), findsOneWidget);
    expect(find.text('Presqu’île, Lyon (69002)'), findsWidgets);
    expect(find.byIcon(HomeIcons.pin), findsWidgets);
    expect(find.text('Studio'), findsWidgets);
    expect(find.text('Courte durée'), findsOneWidget);
    expect(find.text('Annulation'), findsOneWidget);
    expect(find.text('Modérée'), findsWidgets);
    expect(find.text('Visite'), findsOneWidget);
    expect(find.text('Réserver'), findsOneWidget);
    expect(find.textContaining('Studio de 28'), findsOneWidget);
  });

  testWidgets('fiche : équipements, hôte, conditions financières', (
    tester,
  ) async {
    await pumpApp(tester, handler: _handler(), location: location);
    expect(find.text('Ce que propose ce logement'), findsOneWidget);
    expect(find.text('Wi-Fi'), findsOneWidget);
    expect(find.text('Cuisine équipée'), findsOneWidget);
    expect(find.text('Agence Rhône Immo'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Conditions financières'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Séjour minimum'), findsOneWidget);
    expect(find.text('2 nuits'), findsOneWidget);
    expect(find.text('Dépôt de garantie'), findsOneWidget);
    expect(find.textContaining('Annulation modérée'), findsOneWidget);
  });

  testWidgets('fiche : caractéristiques et localisation', (tester) async {
    final app = await pumpApp(tester, handler: _handler(), location: location);
    await tester.scrollUntilVisible(
      find.text('Voir sur la carte'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Caractéristiques'), findsOneWidget);
    expect(find.text('Référence'), findsOneWidget);
    expect(find.text('Publiée le'), findsOneWidget);
    expect(find.textContaining('adresse exacte'), findsOneWidget);

    await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Voir sur la carte'));
    await tester.pumpAndSettle();
    expect(app.router.current, const AppLocation(RouteName.map));
  });

  testWidgets('en-tête : favori et options sans lien vers la fiche', (
    tester,
  ) async {
    await pumpApp(tester, handler: _handler(), location: location);
    expect(find.byTooltip('Retour'), findsOneWidget);
    expect(find.byTooltip('Ajouter aux favoris'), findsOneWidget);

    await tester.tap(find.byTooltip('Plus d’options'));
    await tester.pumpAndSettle();
    expect(find.text('Voir les détails'), findsNothing);
    expect(find.text('Partager l’annonce'), findsWidgets);
  });

  testWidgets('ville et hôte absents : fiche affichée sans carte d’hôte', (
    tester,
  ) async {
    await pumpApp(
      tester,
      location: location,
      handler: (call) {
        if (call.path == '/marketplace/listings/k3m7q9x2v8nb') {
          return {
            'data': {
              ...Fixtures.listingDetail(),
              'city': null,
              'neighbourhood': null,
              'host': {'name': null},
              'min_nights': null,
            },
          };
        }
        return call.path == '/marketplace/favorites' ? Fixtures.page([]) : null;
      },
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Studio lumineux, Presqu’île'), findsOneWidget);
    expect(find.text('Proposé par'), findsNothing);
  });

  testWidgets(
    'réserver : les disponibilités sont lues et les périodes occupées affichées',
    (tester) async {
      final app = await pumpApp(
        tester,
        handler: _handler(),
        location: location,
      );
      await tester.tap(find.text('Réserver'));
      await tester.pumpAndSettle();

      final availability = app.api.calls.singleWhere(
        (c) => c.path.endsWith('/availability'),
      );
      expect(availability.query!.keys, containsAll(['from', 'to']));
      expect(find.textContaining('Déjà réservé : 10 au'), findsOneWidget);
      expect(find.text('Arrivée'), findsOneWidget);
      expect(find.text('Départ'), findsOneWidget);
    },
  );

  testWidgets('réservation : deux roulettes puis le prix du séjour', (
    tester,
  ) async {
    final app = await pumpApp(tester, handler: _handler(), location: location);
    final today = DateUtils.dateOnly(DateTime.now());
    final arrival = DateTime(today.year, today.month, today.day + 40);
    final departure = DateTime(today.year, today.month, today.day + 42);
    await tester.tap(find.text('Réserver'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Arrivée'));
    await tester.pumpAndSettle();
    await pickOnWheel(tester, arrival);
    expect(app.api.calls.where((c) => c.path.endsWith('/quote')), isEmpty);
    await tester.tap(find.text('Départ'));
    await tester.pumpAndSettle();
    await pickOnWheel(tester, departure);

    final quote = app.api.calls.singleWhere((c) => c.path.endsWith('/quote'));
    final sent = '${quote.query ?? quote.body}';
    expect(sent, contains(Formatters.isoDate(arrival)));
    expect(sent, contains(Formatters.isoDate(departure)));
    expect(find.text('Total'), findsOneWidget);
  });

  testWidgets('« Voir sur la carte » centre la carte sur le bien', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      location: location,
      handler: (call) {
        if (call.path == '/marketplace/listings/k3m7q9x2v8nb') {
          return {
            'data': {
              ...Fixtures.listingDetail(),
              'location': {'lat': 45.764, 'lng': 4.8357},
            },
          };
        }
        return _handler()(call);
      },
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Voir sur la carte'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Voir sur la carte'));
    await tester.pumpAndSettle();

    expect(app.router.current, const AppLocation(RouteName.map));
    final camera = MapCamera.of(tester.element(find.byType(TileLayer)));
    expect(camera.center.latitude, closeTo(45.764, .001));
    expect(camera.center.longitude, closeTo(4.8357, .001));
  });

  testWidgets('annonce de location longue : pas de bouton Réserver', (
    tester,
  ) async {
    await pumpApp(
      tester,
      handler: _handler(kind: 'long_term'),
      location: location,
    );
    expect(find.text('Demander une visite'), findsOneWidget);
    expect(find.text('Réserver'), findsNothing);
  });

  testWidgets('demande de visite : validation puis envoi', (tester) async {
    final app = await pumpApp(tester, handler: _handler(), location: location);
    await tester.tap(find.text('Visite'));
    await tester.pumpAndSettle();
    expect(find.text('Demander une visite'), findsOneWidget);

    await tester.tap(find.text('Envoyer la demande'));
    await tester.pumpAndSettle();
    expect(find.text('Indiquez un créneau'), findsOneWidget);
    expect(app.api.calls.where((c) => c.method == 'POST'), isEmpty);

    final day = DateUtils.dateOnly(DateTime.now()).add(const Duration(days: 3));
    await tester.tap(find.text('Choisir le jour'));
    await tester.pumpAndSettle();
    await pickOnWheel(tester, day);
    final slot = DateFormat('EEEE d MMMM y', Formatters.locale).format(day);
    await tester.tap(find.text('Envoyer la demande'));
    await tester.pumpAndSettle();

    final post = app.api.calls.singleWhere((c) => c.method == 'POST');
    expect(post.path, '/marketplace/listings/k3m7q9x2v8nb/visit-requests');
    expect((post.body! as Map)['requested_slot'], slot);
    expect(find.text('Demande envoyée'), findsOneWidget);
  });

  testWidgets('déconnecté : Visite renvoie à la connexion', (tester) async {
    final app = await pumpApp(
      tester,
      handler: _handler(),
      location: location,
      signedIn: false,
    );
    await tester.tap(find.text('Visite'));
    await tester.pumpAndSettle();
    expect(app.router.current, const AppLocation(RouteName.login));
    expect(app.api.calls.where((c) => c.method == 'POST'), isEmpty);
  });

  testWidgets('annonce introuvable : message du serveur et reprise', (
    tester,
  ) async {
    await pumpApp(
      tester,
      handler: (call) => call.path.startsWith('/marketplace/listings/')
          ? problem(404, 'listing_not_found', 'Annonce introuvable.')
          : null,
      location: location,
    );
    expect(find.text('Annonce introuvable.'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
  });

  testWidgets('pas de débordement à 320 px, texte à 200 %', (tester) async {
    await pumpApp(
      tester,
      handler: _handler(),
      location: location,
      size: const Size(320, 640),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
  });
}
