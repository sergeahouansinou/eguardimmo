import 'dart:async';

import '../../../../core/display/list_display_options.dart';
import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/utils/api_error_text.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../models/lease_enums.dart';
import '../models/lease_summary.dart';
import '../services/leases_service.dart';

enum LeaseStatusTab(final String label, final LeasePhase? phase) {
  all('Tous', null),
  running('En cours', LeasePhase.running),
  notice('Préavis', LeasePhase.notice),
  upcoming('À venir', LeasePhase.upcoming),
  draft('Brouillons', LeasePhase.draft),
  ended('Terminés', LeasePhase.ended),
}

enum LeaseRegimeFilter(final String label, final String? key) {
  all('Tous', null),
  unfurnished('Logement vide', 'fr.residential.unfurnished'),
  furnished('Logement meublé', 'fr.residential.furnished'),
  mobility('Bail mobilité', 'fr.residential.mobility'),
  commonLaw('Droit commun', 'fr.common_law'),
}

class LeasesListViewModel(
  final LeasesService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<List<LeaseSummary>> {
  static const maxPages = 100;

  LeaseStatusTab _tab = LeaseStatusTab.all;
  LeaseRegimeFilter _regime = LeaseRegimeFilter.all;
  bool _archived = false;
  String _query = '';
  String? _cursor;
  int _generation = 0;
  int _pages = 0;
  bool _loadingMore = false;
  String? _moreError;

  LeaseStatusTab get tab => _tab;
  LeaseRegimeFilter get regime => _regime;
  bool get archived => _archived;
  String get query => _query;
  bool get loadingMore => _loadingMore;
  String? get moreError => _moreError;
  bool get hasMore => _cursor != null;
  bool get filtersActive => _regime != LeaseRegimeFilter.all || _archived;

  List<LeaseSummary> get _scoped {
    final needle = ListDisplaySpec.fold(_query.trim());
    return [
      for (final lease in state.dataOrNull ?? const <LeaseSummary>[])
        if ((_regime.key == null || lease.regimeKey == _regime.key) &&
            (needle.isEmpty || _haystack(lease).contains(needle)))
          lease,
    ];
  }

  List<LeaseSummary> get visible => [
    for (final lease in _scoped)
      if (_tab.phase == null || lease.phase == _tab.phase) lease,
  ];

  int count(LeaseStatusTab tab) => tab.phase == null
      ? _scoped.length
      : _scoped.where((lease) => lease.phase == tab.phase).length;

  static String _haystack(LeaseSummary lease) => ListDisplaySpec.fold(
    [
      lease.reference,
      lease.mainUnit?.propertyName,
      lease.mainUnit?.reference,
      ...lease.tenants.map((tenant) => tenant.label),
    ].whereType<String>().join(' '),
  );

  void selectTab(LeaseStatusTab tab) {
    if (tab == _tab) return;
    _tab = tab;
    notifySafely();
  }

  void search(String query) {
    final cleaned = query.trim();
    if (cleaned == _query) return;
    _query = cleaned;
    notifySafely();
  }

  Future<void> applyFilters({
    required LeaseRegimeFilter regime,
    required bool archived,
  }) {
    final reload = archived != _archived;
    _regime = regime;
    _archived = archived;
    if (!reload) {
      notifySafely();
      return Future.value();
    }
    return load(keepPrevious: false);
  }

  Future<void> resetFilters() =>
      applyFilters(regime: LeaseRegimeFilter.all, archived: false);

  @override
  void resetForKeyChange() {
    _generation++;
    _cursor = null;
    _loadingMore = false;
    _moreError = null;
  }

  @override
  String messageFor(ApiException error) => ApiErrorText.of(error);

  Future<CursorPage<LeaseSummary>> _page(String? cursor) =>
      _service.page(organization, archived: _archived, cursor: cursor);

  @override
  Future<List<LeaseSummary>> fetch() async {
    final generation = ++_generation;
    _moreError = null;
    _loadingMore = false;
    _pages = 1;
    final first = await _page(null);
    if (generation == _generation) {
      _cursor = first.nextCursor;
      if (_cursor != null) unawaited(_continue(generation));
    }
    return first.items;
  }

  Future<void> retryMore() async {
    if (_cursor == null || _loadingMore) return;
    await _continue(_generation);
  }

  Future<void> _continue(int generation) async {
    _loadingMore = true;
    _moreError = null;
    notifySafely();
    try {
      while (_cursor != null && generation == _generation) {
        if (_pages >= maxPages) {
          _moreError =
              'Liste partielle : trop de baux pour tout afficher. '
              'Les résultats peuvent être incomplets.';
          _cursor = null;
          break;
        }
        final page = await _page(_cursor);
        if (generation != _generation) return;
        _cursor = page.nextCursor;
        _pages++;
        final known = state.dataOrNull ?? const <LeaseSummary>[];
        final ids = {for (final lease in known) lease.id};
        replaceData([
          ...known,
          for (final lease in page.items)
            if (!ids.contains(lease.id)) lease,
        ]);
      }
    } on ApiException catch (error) {
      if (generation == _generation) _moreError = ApiErrorText.of(error);
    } on Exception catch (error, stack) {
      logger.error('Page suivante impossible', error: error, stack: stack);
      if (generation == _generation) {
        _moreError = AsyncViewModel.genericFailure;
      }
    } finally {
      if (generation == _generation) {
        _loadingMore = false;
        notifySafely();
      }
    }
  }
}
