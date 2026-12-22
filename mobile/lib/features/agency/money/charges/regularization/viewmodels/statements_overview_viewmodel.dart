import '../../../../../../core/services/api_exception.dart';
import '../../../../../../core/state/async_view_model.dart';
import '../../../../../../core/utils/api_error_text.dart';
import '../models/regularization_filters.dart';
import '../models/statement_overview.dart';
import '../services/statements_service.dart';

class StatementsOverviewViewModel(
  final StatementsService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<StatementsOverview> {
  static const _maxPages = 100;

  StatementsQuery _query = const StatementsQuery();
  RegularizationStatusFilter _status = RegularizationStatusFilter.all;
  BalanceKind _kind = BalanceKind.all;
  StatementsOverview? _last;
  List<int> _years = const [];
  int? _year;
  bool _loadingMore = false;
  String? _moreError;

  StatementsQuery get query => _query;
  RegularizationStatusFilter get status => _status;
  BalanceKind get kind => _kind;
  StatementsOverview? get last => _last;
  List<int> get years => _years;
  int? get year => _year;
  bool get loadingMore => _loadingMore;
  String? get moreError => _moreError;
  bool get filtersRows => _status.filtersRows || _kind != BalanceKind.all;

  List<StatementRow> visibleRows(StatementsOverview overview) => [
    for (final row in overview.rows)
      if (_status.matches(row) && _kind.matches(row)) row,
  ];

  /// Un filtre que le serveur ne connaît pas s'applique à toutes les lignes :
  /// les pages suivantes sont donc chargées avant l'affichage.
  @override
  Future<StatementsOverview> fetch() async {
    var overview = await _service.overview(organization, _query);
    _years = overview.years;
    _year = overview.year;
    if (!filtersRows) return _last = overview;
    for (var i = 0; i < _maxPages && overview.hasMore; i++) {
      overview = overview.appended(
        await _service.overview(organization, _copy(page: overview.page + 1)),
      );
    }
    return _last = overview;
  }

  Future<void> _change(StatementsQuery next) {
    _query = next;
    _moreError = null;
    return load(keepPrevious: false);
  }

  Future<void> selectStatus(RegularizationStatusFilter status) {
    if (status == _status) return Future.value();
    _status = status;
    return _change(_copy(tab: status.tab, page: 1));
  }

  Future<void> selectKind(BalanceKind kind) {
    if (kind == _kind) return Future.value();
    _kind = kind;
    return _change(_copy(page: 1));
  }

  Future<void> selectYear(int? year) => year == _query.year
      ? Future.value()
      : _change(_copy(year: year, clearYear: year == null, page: 1));

  Future<void> resetFilters() {
    if (_kind == BalanceKind.all && _query.year == null) return Future.value();
    _kind = BalanceKind.all;
    return _change(_copy(clearYear: true, page: 1));
  }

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
