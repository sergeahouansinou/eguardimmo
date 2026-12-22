import '../models/stock_category.dart';
import '../models/stock_item.dart';
import '../models/stock_page.dart';
import '../services/stock_service.dart';
import 'paged_stock_viewmodel.dart';

enum ItemScope() {
  all,
  low,
  category,
}

class StockItemsViewModel(
  final StockService _service,
  final String organization, {
  super.logger,
}) extends PagedStockViewModel<StockItem> {
  ItemScope _scope = ItemScope.all;
  StockCategory? _category;
  String _query = '';

  ItemScope get scope => _scope;

  StockCategory? get category => _category;

  String get query => _query;

  bool get filtered => _scope != ItemScope.all || _query.trim().isNotEmpty;

  @override
  Future<StockPage<StockItem>> fetchPage(int page) => _service.items(
    organization,
    search: _query,
    category: _scope == ItemScope.category ? _category : null,
    lowOnly: _scope == ItemScope.low,
    page: page,
  );

  Future<void> showAll() => _apply(ItemScope.all, null);

  Future<void> showLow() => _apply(ItemScope.low, null);

  Future<void> showCategory(StockCategory category) =>
      _apply(ItemScope.category, category);

  Future<void> search(String query) {
    if (query == _query) return Future.value();
    _query = query;
    return load(keepPrevious: false);
  }

  Future<void> _apply(ItemScope scope, StockCategory? category) {
    _scope = scope;
    _category = category;
    return load(keepPrevious: false);
  }
}
