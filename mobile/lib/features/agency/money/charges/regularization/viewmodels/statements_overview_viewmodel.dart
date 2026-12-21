import '../../../../../../core/services/api_exception.dart';
import '../../../../../../core/state/async_view_model.dart';
import '../../../../../../core/utils/api_error_text.dart';
import '../models/statement_overview.dart';
import '../services/statements_service.dart';

class StatementsOverviewViewModel(
  final StatementsService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<StatementsOverview> {
  StatementsQuery _query = const StatementsQuery();
  bool _loadingMore = false;
  String? _moreError;

  StatementsQuery get query => _query;
  bool get loadingMore => _loadingMore;
  String? get moreError => _moreError;

  @override
  Future<StatementsOverview> fetch() => _service.overview(organization, _query);

  Future<void> _change(StatementsQuery next) {
    _query = next;
    _moreError = null;
    return load(keepPrevious: false);
  }

  Future<void> selectTab(String tab) =>
      tab == _query.tab ? Future.value() : _change(_copy(tab: tab, page: 1));

  Future<void> selectYear(int? year) => year == _query.year
      ? Future.value()
      : _change(_copy(year: year, clearYear: year == null, page: 1));

  Future<void> selectProperty(String? propertyId) =>
      propertyId == _query.propertyId
      ? Future.value()
      : _change(
          _copy(
            propertyId: propertyId,
            clearProperty: propertyId == null,
            page: 1,
          ),
        );

  Future<void> selectSort(String sort, {required bool descending}) =>
      sort == _query.sort && descending == _query.descending
      ? Future.value()
      : _change(_copy(sort: sort, descending: descending, page: 1));

  Future<void> loadMore() async {
    final current = state.dataOrNull;
    if (current == null || !current.hasMore || _loadingMore) return;
    _loadingMore = true;
    _moreError = null;
    notifySafely();
    try {
      final next = await _service.overview(
        organization,
        _copy(page: current.page + 1),
      );
      replaceData(current.appended(next));
    } on ApiException catch (error) {
      _moreError = ApiErrorText.of(error);
    } on FormatException catch (error, stack) {
      logger.error('Page de décomptes illisible', error: error, stack: stack);
      _moreError = AsyncViewModel.genericFailure;
    } finally {
      _loadingMore = false;
      notifySafely();
    }
  }

  Future<void> search(String text) => text == _query.query
      ? Future.value()
      : _change(_copy(query: text, page: 1));

  StatementsQuery _copy({
    int? year,
    bool clearYear = false,
    String? tab,
    String? query,
    String? propertyId,
    bool clearProperty = false,
    String? sort,
    bool? descending,
    int? page,
  }) => StatementsQuery(
    year: clearYear ? null : year ?? _query.year,
    tab: tab ?? _query.tab,
    query: query ?? _query.query,
    propertyId: clearProperty ? null : propertyId ?? _query.propertyId,
    sort: sort ?? _query.sort,
    descending: descending ?? _query.descending,
    page: page ?? _query.page,
  );
}
