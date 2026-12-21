import '../../../../../core/services/api_exception.dart';
import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/utils/api_error_text.dart';
import '../models/listings_page.dart';
import '../services/listings_service.dart';

class ListingsOverviewViewModel(
  final ListingsService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<ListingsPage> {
  ListingsQuery _query = const ListingsQuery();
  bool _loadingMore = false;
  String? _moreFailure;
  int _epoch = 0;

  ListingsQuery get query => _query;
  bool get loadingMore => _loadingMore;
  String? get moreFailure => _moreFailure;

  @override
  Future<ListingsPage> fetch() {
    _epoch++;
    _moreFailure = null;
    return _service.overview(organization, _query, page: 1);
  }

  Future<void> setView(ListingView view) => _apply(_query.copyWith(view: view));

  Future<void> setSearch(String search) =>
      _apply(_query.copyWith(search: search.trim()));

  Future<void> setSort(String sort, {required bool descending}) =>
      _apply(_query.copyWith(sort: sort, descending: descending));

  Future<void> loadMore() async {
    final current = state.dataOrNull;
    if (current == null || !current.hasMore || _loadingMore) return;
    final epoch = _epoch;
    _loadingMore = true;
    _moreFailure = null;
    notifySafely();
    try {
      final next = await _service.overview(
        organization,
        _query,
        page: current.page + 1,
      );
      if (epoch != _epoch) return;
      final known = {for (final row in current.rows) row.listing.id};
      replaceData(
        ListingsPage(
          rows: [
            ...current.rows,
            for (final row in next.rows)
              if (!known.contains(row.listing.id)) row,
          ],
          page: next.page,
          lastPage: next.lastPage,
          total: next.total,
          counts: next.counts,
          kpis: next.kpis,
        ),
      );
    } on ApiException catch (error) {
      if (epoch == _epoch) _moreFailure = ApiErrorText.of(error);
    } on Exception catch (error, stack) {
      logger.error('Page d’annonces illisible', error: error, stack: stack);
      if (epoch == _epoch) _moreFailure = AsyncViewModel.genericFailure;
    } finally {
      _loadingMore = false;
      notifySafely();
    }
  }

  Future<void> _apply(ListingsQuery next) {
    if (next == _query) return Future.value();
    _query = next;
    return load(keepPrevious: false);
  }
}
