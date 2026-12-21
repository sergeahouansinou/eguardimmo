import 'dart:async';

import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/utils/api_error_text.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../models/lease_summary.dart';
import '../services/leases_service.dart';

enum LeaseListFilter(
  final String label,
  final String? phase,
  final bool archived,
) {
  all('Tous', null, false),
  running('En cours', 'running', false),
  upcoming('À venir', 'upcoming', false),
  notice('Congé donné', 'notice', false),
  ended('Terminés', 'ended', false),
  draft('Brouillons', 'draft', false),
  archivedOnly('Archivés', null, true),
}

class LeasesListViewModel(
  final LeasesService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<List<LeaseSummary>> {
  static const maxPages = 100;

  LeaseListFilter _filter = LeaseListFilter.all;
  String _query = '';
  String? _cursor;
  int _generation = 0;
  int _pages = 0;
  bool _loadingMore = false;
  String? _moreError;

  LeaseListFilter get filter => _filter;
  String get query => _query;
  bool get loadingMore => _loadingMore;
  String? get moreError => _moreError;
  bool get hasMore => _cursor != null;

  Future<void> select(LeaseListFilter filter) {
    if (filter == _filter) return Future.value();
    _filter = filter;
    return load(keepPrevious: false);
  }

  Future<void> search(String query) {
    final cleaned = query.trim();
    if (cleaned == _query) return Future.value();
    _query = cleaned;
    return load(keepPrevious: false);
  }

  @override
  void resetForKeyChange() {
    _generation++;
    _cursor = null;
    _loadingMore = false;
    _moreError = null;
  }

  @override
  String messageFor(ApiException error) => ApiErrorText.of(error);

  Future<CursorPage<LeaseSummary>> _page(String? cursor) => _service.page(
    organization,
    phase: _filter.phase,
    archived: _filter.archived,
    q: _query,
    cursor: cursor,
  );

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
              'Affinez la recherche.';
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
