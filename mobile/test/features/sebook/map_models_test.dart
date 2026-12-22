import 'dart:async';

import 'package:dio/dio.dart';
import 'package:eguardimmo/core/state/load_state.dart';
import 'package:eguardimmo/features/sebook/models/listing_enums.dart';
import 'package:eguardimmo/features/sebook/models/listing_filters.dart';
import 'package:eguardimmo/features/sebook/models/map_bounds.dart';
import 'package:eguardimmo/features/sebook/models/map_page.dart';
import 'package:eguardimmo/features/sebook/models/place.dart';
import 'package:eguardimmo/features/sebook/services/device_locator.dart';
import 'package:eguardimmo/features/sebook/services/listing_map_service.dart';
import 'package:eguardimmo/features/sebook/viewmodels/map_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/map_fakes.dart';
import '../../helpers/map_fixtures.dart';

const _zone = MapBounds(south: 48.80, west: 2.30, north: 48.90, east: 2.40);

void main() {
  group('Place', () {
    test('région, coordonnées et sous-titre', () {
      final place = Place.fromJson(MapFixtures.place());
      expect(place.region, 'Val-de-Marne');
      expect(place.latitude, 48.7432);
      expect(place.longitude, 2.4943);
      expect(place.hasCoordinates, isTrue);
      expect(place.subtitle, '94450 · Val-de-Marne · France');
      expect(place.label, 'Limeil-Brévannes (94450)');
    });

    test('éléments absents omis, anciennes réponses toujours lues', () {
      final place = Place.fromJson(Fixtures.place());
      expect(place.hasCoordinates, isFalse);
      expect(place.region, isNull);
      expect(place.subtitle, '69000 · France');
    });

    test('coordonnée non numérique refusée', () {
      expect(
        () => Place.fromJson({...MapFixtures.place(), 'latitude': 'nord'}),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('MapBounds', () {
    test('degrés à six décimales au plus', () {
      const bounds = MapBounds(
        south: 48.12345678,
        west: -2.5,
        north: 49,
        east: 3.0000004,
      );
      expect(bounds.toQuery(), {
        'south': '48.123457',
        'west': '-2.500000',
        'north': '49.000000',
        'east': '3.000000',
      });
    });

    test('petit déplacement ignoré, grand déplacement ou zoom détecté', () {
      const shifted = MapBounds(
        south: 48.801,
        west: 2.301,
        north: 48.901,
        east: 2.401,
      );
      const far = MapBounds(south: 48.90, west: 2.30, north: 49.00, east: 2.40);
      const zoomed = MapBounds(
        south: 48.83,
        west: 2.33,
        north: 48.87,
        east: 2.37,
      );
      expect(shifted.differsFrom(_zone), isFalse);
      expect(far.differsFrom(_zone), isTrue);
      expect(zoomed.differsFrom(_zone), isTrue);
    });
  });

  group('MapPage', () {
    test('lit épingles, total, troncature, agence et couverture', () {
      final page = MapPage.fromBody(
        MapFixtures.page(
          [MapFixtures.pin(coverUrl: 'https://img.test/a.jpg')],
          total: 75,
          truncated: true,
        ),
      );
      expect(page.total, 75);
      expect(page.truncated, isTrue);
      final pin = page.pins.single;
      expect(pin.ref, MapFixtures.studioRef);
      expect(pin.latitude, 48.8566);
      expect(pin.agencyRef, MapFixtures.agencyRef);
      expect(pin.coverUrl, 'https://img.test/a.jpg');
      expect(page.pinFor(MapFixtures.studioRef), same(pin));
      expect(page.pinFor('absente'), isNull);
    });

    test('une annonce sans position n’a pas d’épingle', () {
      final page = MapPage.fromBody(
        MapFixtures.page([MapFixtures.pin(lat: null)], total: 1),
      );
      expect(page.pins, isEmpty);
      expect(page.total, 1);
    });

    test('villes proches : les plus représentées d’abord', () {
      final page = MapPage.fromBody(MapFixtures.threePins());
      expect(page.cityNames, ['Créteil', 'Limeil-Brévannes']);
    });

    test('réponse mal formée refusée', () {
      expect(
        () => MapPage.fromBody({
          'data': <Object?>[],
          'meta': {'total': 'x'},
        }),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('MapViewModel', () {
    MapViewModel build(FakeApiClient api, {DeviceLocator? locator}) =>
        MapViewModel(
          ListingMapService(api),
          locator ?? FakeDeviceLocator(const LocationFound(48.85, 2.35)),
        );

    test('requête : bornes et filtres, sans tri', () async {
      final api = FakeApiClient((_) => MapFixtures.threePins());
      final model = build(api);
      await model.applyFilters(
        const ListingFilters(
          kind: ListingKind.longTerm,
          sort: ListingSort.priceAsc,
        ),
        _zone,
      );

      final query = api.calls.single.query!;
      expect(api.calls.single.path, '/marketplace/listings/map');
      expect(query['south'], '48.800000');
      expect(query['kind'], 'long_term');
      expect(query.containsKey('sort'), isFalse);
      expect(model.page.pins, hasLength(3));
    });

    test('chargement visible puis résultat ; zone vide signalée', () async {
      final gate = Completer<Object?>();
      final model = build(_Gated(gate));

      final pending = model.search(_zone);
      expect(model.busy, isTrue);
      gate.complete(MapFixtures.threePins());
      expect(await pending, MapSearchOutcome.found);
      expect(model.busy, isFalse);

      expect(await model.search(_zone), MapSearchOutcome.empty);
      expect(model.page.total, 0);
    });

    test('échec : message conservé, pas de zone vide trompeuse', () async {
      final api = FakeApiClient((_) => networkFailure());
      final model = build(api);
      expect(await model.search(_zone), MapSearchOutcome.failed);
      expect(model.state, isA<Failed<MapPage>>());
      expect(
        model.failure,
        'Connexion impossible. Vérifiez votre réseau et réessayez.',
      );
    });

    test('« zone déplacée » seulement après un vrai déplacement', () async {
      final model = build(FakeApiClient((_) => MapFixtures.threePins()));
      await model.search(_zone);
      model.viewChanged(_zone);
      expect(model.moved, isFalse);
      model.viewChanged(
        const MapBounds(south: 49.0, west: 2.30, north: 49.1, east: 2.40),
      );
      expect(model.moved, isTrue);
    });

    test('sélection : retirée si l’épingle sort des résultats', () async {
      var wide = true;
      final model = build(
        FakeApiClient(
          (_) => wide
              ? MapFixtures.threePins()
              : MapFixtures.page([MapFixtures.pin(ref: MapFixtures.villaRef)]),
        ),
      );
      await model.search(_zone);
      model.select(model.page.pins.first);
      expect(model.selected!.ref, MapFixtures.studioRef);

      wide = false;
      await model.search(_zone);
      expect(model.selected, isNull);
    });

    test(
      'compteur de filtres : total de la zone visible, null sans zone',
      () async {
        final api = FakeApiClient(
          (call) => MapFixtures.page(const [], total: 7),
        );
        final model = build(api);
        expect(await model.countIn(ListingFilters.empty), isNull);
        model.viewChanged(_zone);
        expect(await model.countIn(ListingFilters.empty), 7);
      },
    );

    test(
      'position : une demande, recentrage, second appui retire le repère',
      () async {
        final locator = FakeDeviceLocator(const LocationFound(48.85, 2.35));
        final model = build(
          FakeApiClient((_) => MapFixtures.threePins()),
          locator: locator,
        );

        final outcome = await model.toggleLocation();
        expect(outcome, isA<LocationFound>());
        expect(model.me, (latitude: 48.85, longitude: 2.35));
        expect(model.focus!.zoom, MapViewModel.positionZoom);

        expect(await model.toggleLocation(), isNull);
        expect(model.me, isNull);
        expect(locator.calls, 1);
      },
    );

    test('position refusée : aucun repère, message transmis', () async {
      final model = build(
        FakeApiClient((_) => MapFixtures.threePins()),
        locator: FakeDeviceLocator(
          const LocationUnavailable('Position refusée.'),
        ),
      );
      final outcome = await model.toggleLocation();
      expect(outcome, isA<LocationUnavailable>());
      expect(model.me, isNull);
      expect(model.focus, isNull);
    });

    test('recentrage : le numéro change à chaque demande', () {
      final model = build(FakeApiClient((_) => null));
      model.focusOn(48.85, 2.35);
      final first = model.focus!.serial;
      model.focusOn(48.85, 2.35);
      expect(model.focus!.serial, first + 1);
      expect(model.focus!.zoom, MapViewModel.placeZoom);
    });
  });
}

class _Gated(final Completer<Object?> gate) extends FakeApiClient {
  this : super((_) => MapFixtures.page(const []));

  var _first = true;

  @override
  Future<Object?> get(
    String path, {
    Map<String, Object?>? query,
    CancelToken? cancelToken,
  }) {
    if (_first) {
      _first = false;
      return gate.future;
    }
    return super.get(path, query: query, cancelToken: cancelToken);
  }
}
