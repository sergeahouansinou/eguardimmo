import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/theme/brightness.dart';
import '../models/listing_map_pin.dart';
import '../models/map_bounds.dart';
import '../models/place_search_result.dart';
import '../services/device_locator.dart';
import '../services/map_tiles.dart';
import '../viewmodels/explore_viewmodel.dart';
import '../viewmodels/map_viewmodel.dart';
import '../widgets/home/home_header.dart';
import '../widgets/home/home_style.dart';
import '../widgets/home/home_toast.dart';
import '../widgets/map/listing_preview_panel.dart';
import '../widgets/map/map_canvas.dart';
import '../widgets/map/map_controls.dart';
import '../widgets/map/map_filters_sheet.dart';
import '../widgets/map/map_style.dart';

/// Onglet Explorer : carte des annonces, aperçu d'un bien en feuille basse,
/// recherche de lieu et filtres.
class const MapScreen({super.key}) extends StatefulWidget {
  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState()
    extends State<MapScreen>
    with SingleTickerProviderStateMixin {
  static const _parisCenter = LatLng(48.8566, 2.3522);
  static const _cityZoom = 11.0;
  static const _emptyZone =
      'Aucun bien dans cette zone. Déplacez la carte pour explorer.';

  final _controller = MapController();
  late final AnimationController _glide;
  late final MapViewModel _model = context.read<MapViewModel>();
  late final MapTiles _tiles = context.read<MapTiles>();
  late final TileProvider _tileProvider = _tiles.provider();
  LatLng _glideFrom = _parisCenter;
  LatLng _glideTo = _parisCenter;
  double _zoomFrom = _cityZoom;
  double _zoomTo = _cityZoom;
  int _handledFocus = 0;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _glide = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    )..addListener(_glideStep);
    _model.addListener(_onModel);
    _handledFocus = _model.focus?.serial ?? 0;
  }

  @override
  void dispose() {
    _model.removeListener(_onModel);
    _glide.dispose();
    _controller.dispose();
    super.dispose();
  }

  late final (LatLng, double) _initialCamera = _startCamera();

  (LatLng, double) _startCamera() {
    final asked = _model.takeRequested();
    if (asked != null) {
      return (LatLng(asked.latitude, asked.longitude), asked.zoom);
    }
    final place = context.read<ExploreViewModel>().filters.place;
    if (place != null && place.hasCoordinates) {
      return (
        LatLng(place.latitude!, place.longitude!),
        MapViewModel.placeZoom,
      );
    }
    return (_parisCenter, _cityZoom);
  }

  MapBounds get _bounds => boundsOf(_controller.camera);

  void _onModel() {
    final focus = _model.focus;
    if (!_ready || focus == null || focus.serial == _handledFocus) return;
    _handledFocus = focus.serial;
    _model.takeRequested();
    unawaited(_flyTo(focus));
  }

  void _onReady() {
    _ready = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_search(announceEmpty: false));
    });
  }

  void _onCamera(MapCamera camera) {
    void report() {
      if (mounted) _model.viewChanged(boundsOf(camera));
    }

    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) => report());
    } else {
      report();
    }
  }

  void _glideStep() {
    final t = Curves.easeInOut.transform(_glide.value);
    _controller.move(
      LatLng(
        _glideFrom.latitude + (_glideTo.latitude - _glideFrom.latitude) * t,
        _glideFrom.longitude + (_glideTo.longitude - _glideFrom.longitude) * t,
      ),
      _zoomFrom + (_zoomTo - _zoomFrom) * t,
    );
  }

  Future<void> _glideToCamera(LatLng center, double zoom) async {
    final camera = _controller.camera;
    _glideFrom = camera.center;
    _zoomFrom = camera.zoom;
    _glideTo = center;
    _zoomTo = zoom;
    try {
      await _glide.forward(from: 0).orCancel;
    } on TickerCanceled {
      return;
    }
  }

  Future<void> _flyTo(MapFocus focus) async {
    await _glideToCamera(LatLng(focus.latitude, focus.longitude), focus.zoom);
    if (mounted) await _search();
  }

  Future<void> _search({bool announceEmpty = true}) async {
    final outcome = await _model.search(_bounds);
    if (!mounted) return;
    switch (outcome) {
      case MapSearchOutcome.empty when announceEmpty:
        showHomeToast(context, _emptyZone);
      case MapSearchOutcome.failed:
        showHomeToast(
          context,
          _model.failure ?? 'Recherche impossible. Réessayez.',
          warning: true,
        );
      case MapSearchOutcome.found ||
          MapSearchOutcome.empty ||
          MapSearchOutcome.superseded:
        break;
    }
  }

  void _select(ListingMapPin pin) {
    _model.select(pin);
    final camera = _controller.camera;
    final height = camera.nonRotatedSize.height;
    final anchor = (height - MapLayout.panelHeight - 44).clamp(
      80.0,
      MapLayout.selectedAnchor,
    );
    final point = camera.latLngToScreenOffset(
      LatLng(pin.latitude, pin.longitude),
    );
    final shift = point.dy - anchor;
    if (shift <= 0) return;
    final center = camera.nonRotatedSize.center(Offset.zero);
    unawaited(
      _glideToCamera(
        camera.screenOffsetToLatLng(center + Offset(0, shift)),
        camera.zoom,
      ),
    );
  }

  Future<void> _openSearch() async {
    final result = await Navigator.pushNamed<Object?>(
      context,
      RouteName.placeSearch,
    );
    if (!mounted || result is! PlaceSearchResult) return;
    switch (result) {
      case ChosenPlace(:final place) when place.hasCoordinates:
        _model.focusOn(place.latitude!, place.longitude!);
      case ChosenPlace():
        showHomeToast(
          context,
          'Ce lieu n’a pas de position connue sur la carte.',
          warning: true,
        );
      case AroundMe():
        await _locate(force: true);
    }
  }

  Future<void> _locate({bool force = false}) async {
    final outcome = await (force ? _model.locate() : _model.toggleLocation());
    if (!mounted) return;
    switch (outcome) {
      case LocationFound():
        showHomeToast(context, 'Carte centrée sur votre position');
      case LocationUnavailable(:final message):
        showHomeToast(context, message, warning: true);
      case null:
        break;
    }
  }

  Future<void> _openFilters() async {
    final page = _model.state.dataOrNull;
    final filters = await showMapFiltersSheet(
      context,
      initial: _model.filters,
      initialCount: _model.moved ? null : page?.total,
      counter: (draft, token) => _model.countIn(draft, cancelToken: token),
    );
    if (filters == null || !mounted) return;
    final active = mapFilterCount(filters);
    showHomeToast(
      context,
      active == 0
          ? 'Aucun filtre actif'
          : '$active ${active > 1 ? 'filtres appliqués' : 'filtre appliqué'}',
    );
    final outcome = await _model.applyFilters(filters, _bounds);
    if (!mounted || outcome != MapSearchOutcome.failed) return;
    showHomeToast(
      context,
      _model.failure ?? 'Recherche impossible. Réessayez.',
      warning: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<MapViewModel>();
    final reserve = MediaQuery.paddingOf(context).bottom;
    final selected = model.selected;
    final (center, zoom) = _initialCamera;
    return Scaffold(
      backgroundColor: HomeColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const HomeHeader(subtitle: 'Explorer'),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: reserve),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: MapCanvas(
                        controller: _controller,
                        initialCenter: center,
                        initialZoom: zoom,
                        urlTemplate: _tiles.urlTemplate,
                        tileProvider: _tileProvider,
                        pins: model.page.pins,
                        selectedRef: selected?.ref,
                        me: model.me,
                        onPin: _select,
                        onMapTap: model.clearSelection,
                        onReady: _onReady,
                        onCamera: _onCamera,
                      ),
                    ),
                    Positioned(
                      left: MapLayout.sideInset,
                      top: MapLayout.searchTop + MapLayout.searchHeight + 4,
                      child: IgnorePointer(
                        child: Text(
                          _tiles.attribution,
                          style: TextStyle(
                            fontSize: 10,
                            height: 12 / 10,
                            color: HomeColors.text2,
                            backgroundColor: EgBrightness.pick(
                              const Color(0xCCFFFFFF),
                              const Color(0xCC1F1F1F),
                            ),
                          ),
                        ),
                      ),
                    ),
                    MapSearchBar(onTap: _openSearch),
                    if (selected == null && (model.moved || model.busy))
                      MapZonePill(busy: model.busy, onTap: _search),
                    if (selected == null) ...[
                      MapRoundButton(
                        bottom: MapLayout.filterBottom,
                        icon: HomeIcons.filter,
                        label: 'Filtres',
                        badge: mapFilterCount(model.filters),
                        onTap: _openFilters,
                      ),
                      MapRoundButton(
                        bottom: MapLayout.positionBottom,
                        icon: MapIcons.myPosition,
                        label: 'Ma position',
                        pressed: model.me != null,
                        onTap: _locate,
                      ),
                      MapCountChip(text: _countText(model)),
                    ] else
                      ListingPreviewPanel(
                        pin: selected,
                        onClose: model.clearSelection,
                        onOpenListing: () => Navigator.pushNamed<Object?>(
                          context,
                          RouteName.listing,
                          arguments: ListingArgs(selected.ref),
                        ),
                        onOpenAgency: selected.agencyRef == null
                            ? null
                            : () => Navigator.pushNamed<Object?>(
                                context,
                                RouteName.agency,
                                arguments: AgencyArgs(selected.agencyRef!),
                              ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _countText(MapViewModel model) {
    final page = model.state.dataOrNull;
    if (page != null) return MapCountChip.label(page.total);
    return model.failure ?? 'Recherche des biens…';
  }
}
