import 'package:flutter/foundation.dart';

import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/utils/api_error_text.dart';
import '../models/stock_page.dart';

class const PagedRows<T>({
  required final List<T> items,
  required final int page,
  required final bool hasMore,
  required final int total,
}) {}

abstract class PagedStockViewModel<T>({super.logger})
    extends AsyncViewModel<PagedRows<T>> {
  bool _loadingMore = false;
  String? _moreFailure;

  bool get loadingMore => _loadingMore;

  String? get moreFailure => _moreFailure;

  @protected
  Future<StockPage<T>> fetchPage(int page);

  @override
  Future<PagedRows<T>> fetch() async {
    _moreFailure = null;
    final first = await fetchPage(1);
    return PagedRows(
      items: first.items,
      page: first.page,
      hasMore: first.hasMore,
      total: first.total,
    );
  }

  Future<void> loadMore() async {
    final current = state.dataOrNull;
    if (current == null ||
        !current.hasMore ||
        _loadingMore ||
        state.isLoading) {
      return;
    }
    _loadingMore = true;
    _moreFailure = null;
    notifySafely();
    try {
      final next = await fetchPage(current.page + 1);
      replaceData(
        PagedRows(
          items: [...current.items, ...next.items],
          page: next.page,
          hasMore: next.hasMore,
          total: next.total,
        ),
      );
    } on ApiException catch (error) {
      _moreFailure = ApiErrorText.of(error);
    } on Exception catch (error, stack) {
      logger.error('Page suivante impossible', error: error, stack: stack);
      _moreFailure = AsyncViewModel.genericFailure;
    } finally {
      _loadingMore = false;
      notifySafely();
    }
  }
}
