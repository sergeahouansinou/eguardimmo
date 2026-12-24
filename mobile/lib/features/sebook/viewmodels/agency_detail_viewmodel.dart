import '../../../core/services/api_exception.dart';
import '../../../core/state/async_view_model.dart';
import '../models/agency.dart';
import '../models/listing.dart';
import '../models/listing_enums.dart';
import '../services/agencies_service.dart';

/// Les trois onglets de la fiche d'agence : toutes les annonces, ou une durée.
enum AgencyTab(final String label, final ListingKind? kind) {
  all('Toutes', null),
  longTerm('Longue durée', ListingKind.longTerm),
  shortStay('Courte durée', ListingKind.shortStay),
}

/// Fiche d'une agence et ses annonces, une liste paginée par onglet chargée
/// à la première ouverture de l'onglet.
class AgencyDetailViewModel(
  final AgenciesService _service,
  final String ref, {
  super.logger,
}) extends AsyncViewModel<AgencyDetail> {
  AgencyTab _tab = AgencyTab.all;
  final Map<AgencyTab, ListingPage> _pages = {};
  final Map<AgencyTab, String> _failures = {};
  final Set<AgencyTab> _loading = {};
  final Set<AgencyTab> _loadingMore = {};
  bool _disposed = false;

  AgencyTab get tab => _tab;
  ListingPage? get page => _pages[_tab];
  String? get listingsFailure => _failures[_tab];
  bool get listingsLoading => _loading.contains(_tab);
  bool get loadingMore => _loadingMore.contains(_tab);

  @override
  Future<AgencyDetail> fetch() => _service.agency(ref);

  @override
  Future<void> load({bool keepPrevious = true}) async {
    await super.load(keepPrevious: keepPrevious);
    if (state.dataOrNull != null) await _loadTab(_tab, force: true);
  }

  Future<void> selectTab(AgencyTab tab) async {
    if (tab == _tab) return;
    _tab = tab;
    notifySafely();
    if (!_pages.containsKey(tab)) await _loadTab(tab);
  }

  Future<void> reloadListings() => _loadTab(_tab, force: true);

  Future<void> loadMore() async {
    final tab = _tab;
    final current = _pages[tab];
    if (current == null || !current.hasMore || !_loadingMore.add(tab)) return;
    _failures.remove(tab);
    notifySafely();
    try {
      final next = await _service.listings(
        ref,
        kind: tab.kind,
        after: current.nextCursor,
      );
      if (_disposed) return;
      _pages[tab] = ListingPage(
        items: [...current.items, ...next.items],
        nextCursor: next.nextCursor,
      );
    } on ApiException catch (error) {
      _failures[tab] = error.message;
    } on Exception catch (error, stack) {
      logger.error(
        'Annonces suivantes impossibles',
        error: error,
        stack: stack,
      );
      _failures[tab] = AsyncViewModel.genericFailure;
    } finally {
      _loadingMore.remove(tab);
      notifySafely();
    }
  }

  Future<void> _loadTab(AgencyTab tab, {bool force = false}) async {
    if (!_loading.add(tab)) return;
    _failures.remove(tab);
    if (force) _pages.remove(tab);
    notifySafely();
    try {
      final result = await _service.listings(ref, kind: tab.kind);
      if (_disposed) return;
      _pages[tab] = result;
    } on ApiException catch (error) {
      _failures[tab] = error.message;
    } on Exception catch (error, stack) {
      logger.error(
        'Annonces de l’agence impossibles',
        error: error,
        stack: stack,
      );
      _failures[tab] = AsyncViewModel.genericFailure;
    } finally {
      _loading.remove(tab);
      notifySafely();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
