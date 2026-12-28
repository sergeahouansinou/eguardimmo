import 'dart:async';

import 'package:dio/dio.dart';

import '../../../core/state/async_view_model.dart';
import '../../../core/state/load_state.dart';
import '../models/listing_filters.dart';
import '../models/listing_map_pin.dart';
import '../models/map_bounds.dart';
import '../models/map_page.dart';
import '../services/device_locator.dart';
import '../services/listing_map_service.dart';

/// Recentrage demandé à la carte : [serial] distingue deux demandes
/// successives sur le même point.
class const MapFocus({
  required final double latitude,
  required final double longitude,
  required final double zoom,
  required final int serial,
}) {}

enum MapSearchOutcome() {
  found,
  empty,
  failed,
  superseded,
}

class MapViewModel(
  final ListingMapService _service,
  final DeviceLocator _locator, {
  super.logger,
}) extends AsyncViewModel<MapPage> {
  static const placeZoom = 12.5;
  static const positionZoom = 14.0;

  ListingFilters _filters = ListingFilters.empty;
  CancelToken? _inFlight;
  MapBounds? _requested;
  MapBounds? _queried;
  MapBounds? _view;
  ListingMapPin? _selected;
  MapFocus? _focus;
  ({double latitude, double longitude})? _me;
  bool _locating = false;
  int _searchSerial = 0;

  ListingFilters get filters => _filters;

  ListingMapPin? get selected => _selected;

  MapFocus? get focus => _focus;

  MapFocus? _asked;

  /// Demande venue d'un autre écran : la carte la lit même créée après coup.
  void showPlace(double latitude, double longitude) {
    focusOn(latitude, longitude, zoom: positionZoom);
    _asked = _focus;
  }

  MapFocus? takeRequested() {
    final asked = _asked;
    _asked = null;
    return asked;
  }

  ({double latitude, double longitude})? get me => _me;

  bool get locating => _locating;

  bool get busy => state.isLoading;

  String? get failure => switch (state) {
    Failed<MapPage>(:final message) => message,
    _ => null,
  };

  MapPage get page => state.dataOrNull ?? MapPage.empty;

  /// Vrai quand la carte ne montre plus la zone dont les biens sont affichés.
  bool get moved {
    final view = _view;
    final queried = _queried;
    if (view == null) return false;
    return queried == null || view.differsFrom(queried);
  }

  @override
  Future<MapPage> fetch() {
    _inFlight?.cancel();
    final token = _inFlight = CancelToken();
    final bounds = _requested;
    if (bounds == null) {
      throw StateError('Recherche de zone sans zone demandée');
    }
    return _service.listings(bounds, _filters, cancelToken: token);
  }

  /// Mémorise la zone visible sans interroger l'API.
  void viewChanged(MapBounds bounds) {
    final before = moved;
    _view = bounds;
    if (before != moved) notifySafely();
  }

  Future<MapSearchOutcome> search(MapBounds bounds) async {
    _requested = bounds;
    _view ??= bounds;
    final serial = ++_searchSerial;
    await load();
    if (serial != _searchSerial) return MapSearchOutcome.superseded;
    final current = state;
    if (current is! Loaded<MapPage>) return MapSearchOutcome.failed;
    _queried = bounds;
    final selected = _selected;
    if (selected != null && current.data.pinFor(selected.ref) == null) {
      _selected = null;
    }
    notifySafely();
    return current.data.total == 0
        ? MapSearchOutcome.empty
        : MapSearchOutcome.found;
  }

  Future<MapSearchOutcome> applyFilters(
    ListingFilters filters,
    MapBounds bounds,
  ) {
    _filters = filters;
    return search(bounds);
  }

  /// Nombre de biens de la zone visible pour des filtres en cours de saisie ;
  /// null tant que la carte n'a pas annoncé sa zone.
  Future<int?> countIn(ListingFilters draft, {CancelToken? cancelToken}) async {
    final bounds = _view ?? _queried;
    if (bounds == null) return null;
    final result = await _service.listings(
      bounds,
      draft,
      cancelToken: cancelToken,
    );
    return result.total;
  }

  void select(ListingMapPin pin) {
    if (_selected?.ref == pin.ref) return;
    _selected = pin;
    notifySafely();
  }

  void clearSelection() {
    if (_selected == null) return;
    _selected = null;
    notifySafely();
  }

  void focusOn(double latitude, double longitude, {double zoom = placeZoom}) {
    _focus = MapFocus(
      latitude: latitude,
      longitude: longitude,
      zoom: zoom,
      serial: (_focus?.serial ?? 0) + 1,
    );
    notifySafely();
  }

  /// Un second appui sur « Ma position » retire le repère ; le premier
  /// demande la position, une seule fois, et recentre la carte.
  Future<LocationOutcome?> toggleLocation() async {
    if (_me == null) return locate();
    _me = null;
    notifySafely();
    return null;
  }

  Future<LocationOutcome?> locate() async {
    if (_locating) return null;
    _locating = true;
    notifySafely();
    try {
      final outcome = await _locator.locate();
      if (outcome is LocationFound) {
        _me = (latitude: outcome.latitude, longitude: outcome.longitude);
        focusOn(outcome.latitude, outcome.longitude, zoom: positionZoom);
      }
      return outcome;
    } on Exception catch (error, stack) {
      logger.error('Position impossible', error: error, stack: stack);
      return const LocationUnavailable(
        'Position indisponible pour le moment. Réessayez.',
      );
    } finally {
      _locating = false;
      notifySafely();
    }
  }

  @override
  void dispose() {
    _inFlight?.cancel();
    super.dispose();
  }
}
