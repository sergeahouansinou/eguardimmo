import 'dart:async';

import 'package:dio/dio.dart';

import '../../../core/services/api_exception.dart';
import '../../../core/state/async_view_model.dart';
import '../models/agency.dart';
import '../services/agencies_service.dart';

/// Annuaire des agences : recherche par nom (après une courte pause de
/// saisie), zone, pages par curseur. Les zones se chargent à part, à la
/// première ouverture de la feuille.
class AgenciesViewModel(
  final AgenciesService _service, {
  super.logger,
  final Duration debounce = const Duration(milliseconds: 350),
}) extends AsyncViewModel<AgencyPage> {
  String _query = '';
  AgencyZone? _zone;
  Timer? _timer;
  CancelToken? _cancel;
  bool _loadingMore = false;
  String? _moreFailure;
  List<AgencyZone>? _zones;
  String? _zonesFailure;
  bool _zonesLoading = false;
  bool _disposed = false;

  String get query => _query;
  AgencyZone? get zone => _zone;
  bool get filtered => _effectiveQuery.isNotEmpty || _zone != null;
  bool get loadingMore => _loadingMore;
  String? get moreFailure => _moreFailure;
  List<AgencyZone>? get zones => _zones;
  String? get zonesFailure => _zonesFailure;
  bool get zonesLoading => _zonesLoading;

  String get _effectiveQuery {
    final text = _query.trim();
    return text.length >= AgenciesService.minQueryLength ? text : '';
  }

  @override
  Future<AgencyPage> fetch() {
    _cancel?.cancel();
    final token = _cancel = CancelToken();
    _moreFailure = null;
    return _service.agencies(
      query: _effectiveQuery,
      zone: _zone?.slug,
      cancelToken: token,
    );
  }

  void search(String text) {
    final before = _effectiveQuery;
    _query = text;
    if (_effectiveQuery == before) return;
    _timer?.cancel();
    _timer = Timer(debounce, () => load(keepPrevious: false));
  }

  void selectZone(AgencyZone? zone) {
    if (zone?.slug == _zone?.slug) return;
    _zone = zone;
    _timer?.cancel();
    load(keepPrevious: false);
  }

  void reset() {
    _timer?.cancel();
    _query = '';
    _zone = null;
    load(keepPrevious: false);
  }

  Future<void> loadZones() async {
    if (_zonesLoading || _zones != null) return;
    _zonesLoading = true;
    _zonesFailure = null;
    notifySafely();
    try {
      _zones = await _service.zones();
    } on ApiException catch (error) {
      _zonesFailure = error.message;
    } on Exception catch (error, stack) {
      logger.error('Zones d’agences indisponibles', error: error, stack: stack);
      _zonesFailure = AsyncViewModel.genericFailure;
    } finally {
      _zonesLoading = false;
      notifySafely();
    }
  }

  Future<void> loadMore() async {
    final page = state.dataOrNull;
    if (page == null || !page.hasMore || _loadingMore) return;
    _loadingMore = true;
    _moreFailure = null;
    notifySafely();
    try {
      final next = await _service.agencies(
        query: _effectiveQuery,
        zone: _zone?.slug,
        after: page.nextCursor,
      );
      if (_disposed) return;
      replaceData(
        AgencyPage(
          items: [...page.items, ...next.items],
          nextCursor: next.nextCursor,
        ),
      );
    } on ApiException catch (error) {
      _moreFailure = error.message;
    } on Exception catch (error, stack) {
      logger.error('Agences suivantes impossibles', error: error, stack: stack);
      _moreFailure = AsyncViewModel.genericFailure;
    } finally {
      _loadingMore = false;
      notifySafely();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _cancel?.cancel();
    super.dispose();
  }
}
