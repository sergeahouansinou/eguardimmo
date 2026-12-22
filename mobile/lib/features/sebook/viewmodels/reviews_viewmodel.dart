import '../../../core/services/api_exception.dart';
import '../../../core/state/async_view_model.dart';
import '../models/review.dart';
import '../services/marketplace_service.dart';

/// Avis d'une annonce : filtre et tri côté serveur, pages par curseur, et avis
/// du compte courant (affiché en tête tant qu'il est en modération).
class ReviewsViewModel(
  final MarketplaceService _service,
  final String ref, {
  final int perPage = 20,
  final bool agency = false,
  super.logger,
}) extends AsyncViewModel<ReviewsPage> {
  ReviewFilter _filter = ReviewFilter.all;
  ReviewSort _sort = ReviewSort.recent;
  bool _loadingMore = false;
  String? _moreFailure;
  ListingReview? _mine;
  bool _disposed = false;

  ReviewFilter get filter => _filter;
  ReviewSort get sort => _sort;
  bool get loadingMore => _loadingMore;
  String? get moreFailure => _moreFailure;
  ListingReview? get mine => _mine;

  @override
  Future<ReviewsPage> fetch() => _service.reviews(
    ref,
    filter: _filter,
    sort: _sort,
    perPage: perPage,
    agency: agency,
  );

  void select(ReviewFilter filter) {
    if (filter == _filter) return;
    _filter = filter;
    _moreFailure = null;
    load();
  }

  void order(ReviewSort sort) {
    if (sort == _sort) return;
    _sort = sort;
    _moreFailure = null;
    load();
  }

  Future<void> loadMore() async {
    final page = state.dataOrNull;
    if (page == null || !page.hasMore || _loadingMore) return;
    _loadingMore = true;
    _moreFailure = null;
    notifySafely();
    try {
      final next = await _service.reviews(
        ref,
        filter: _filter,
        sort: _sort,
        cursor: page.nextCursor,
        perPage: perPage,
        agency: agency,
      );
      if (_disposed) return;
      replaceData(
        ReviewsPage(
          items: [...page.items, ...next.items],
          nextCursor: next.nextCursor,
          summary: next.summary,
        ),
      );
    } on ApiException catch (error) {
      _moreFailure = error.message;
    } on Exception catch (error, stack) {
      logger.error('Avis suivants impossibles', error: error, stack: stack);
      _moreFailure = AsyncViewModel.genericFailure;
    } finally {
      _loadingMore = false;
      notifySafely();
    }
  }

  Future<void> loadMine() async {
    try {
      _mine = await _service.myReview(ref);
    } on ApiException catch (error) {
      if (error.isUnauthorized) {
        _mine = null;
      } else {
        logger.warning('Avis du compte indisponible', error: error);
      }
    } on Exception catch (error, stack) {
      logger.error('Avis du compte indisponible', error: error, stack: stack);
    }
    notifySafely();
  }

  void submitted(ListingReview review) {
    _mine = review;
    notifySafely();
    load();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
