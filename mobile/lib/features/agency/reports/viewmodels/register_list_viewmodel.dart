import 'package:flutter/foundation.dart';

import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/utils/api_error_text.dart';
import '../models/register_page.dart';

/// Liste de registre chargée page après page : la première au chargement, les
/// suivantes à la demande. Un échec de page suivante ne vide pas la liste.
abstract class RegisterListViewModel<T>({
  final String forbiddenMessage =
      'Votre rôle ne donne pas accès à ce registre.',
  super.logger,
}) extends AsyncViewModel<List<T>> {
  int _loaded = 0;
  int _generation = 0;
  int _total = 0;
  bool _hasMore = false;
  bool _loadingMore = false;
  String? _loadMoreError;

  bool get hasMore => _hasMore;
  bool get loadingMore => _loadingMore;
  String? get loadMoreError => _loadMoreError;
  int get total => _total;

  @protected
  Future<RegisterPage<T>> loadPage(int page);

  @override
  Future<List<T>> fetch() async {
    final generation = ++_generation;
    final page = await loadPage(1);
    if (generation != _generation) return page.items;
    _loaded = 1;
    _total = page.meta.total;
    _hasMore = page.meta.hasMore;
    _loadMoreError = null;
    return page.items;
  }

  @override
  String messageFor(ApiException error) =>
      error.isForbidden ? '$forbiddenMessage ${error.message}' : error.message;

  Future<void> loadMore() async {
    final current = state.dataOrNull;
    if (current == null || !_hasMore || _loadingMore) return;
    _loadingMore = true;
    _loadMoreError = null;
    notifySafely();
    final generation = _generation;
    try {
      final page = await loadPage(_loaded + 1);
      if (generation != _generation) return;
      _loaded += 1;
      _total = page.meta.total;
      _hasMore = page.meta.hasMore;
      replaceData([...current, ...page.items]);
    } on ApiException catch (error) {
      _loadMoreError = ApiErrorText.of(error);
    } on FormatException catch (error, stack) {
      logger.error('Page de registre illisible', error: error, stack: stack);
      _loadMoreError = AsyncViewModel.genericFailure;
    } finally {
      _loadingMore = false;
      notifySafely();
    }
  }
}
