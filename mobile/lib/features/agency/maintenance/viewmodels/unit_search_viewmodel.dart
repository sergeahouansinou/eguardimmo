import 'package:flutter/foundation.dart';

import '../../../../core/services/api_exception.dart';
import '../../../../core/services/app_logger.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/utils/api_error_text.dart';
import '../models/form_references.dart';
import '../services/maintenance_catalog_service.dart';

class UnitSearchViewModel(
  final MaintenanceCatalogService _catalog,
  final String organization, {
  final AppLogger logger = const AppLogger(),
}) extends ChangeNotifier {
  final List<UnitOption> _items = [];
  String _query = '';
  String? _cursor;
  String? _failure;
  bool _loading = false;
  bool _disposed = false;
  int _generation = 0;

  List<UnitOption> get items => List.unmodifiable(_items);

  String get query => _query;

  String? get failure => _failure;

  bool get loading => _loading;

  bool get hasMore => _cursor != null;

  bool get searchTooShort => _query.isNotEmpty && _query.length < 2;

  Future<void> search(String query) {
    _query = query.trim();
    _items.clear();
    _cursor = null;
    return _fetch(reset: true);
  }

  Future<void> loadMore() {
    if (_cursor == null || _loading) return Future.value();
    return _fetch(reset: false);
  }

  Future<void> retry() => _fetch(reset: _items.isEmpty);

  Future<void> _fetch({required bool reset}) async {
    final generation = ++_generation;
    _loading = true;
    _failure = null;
    _notify();
    try {
      final page = await _catalog.units(
        organization,
        search: _query,
        cursor: reset ? null : _cursor,
      );
      if (generation != _generation) return;
      _items.addAll(page.items);
      _cursor = page.nextCursor;
    } on ApiException catch (error) {
      if (generation != _generation) return;
      _failure = ApiErrorText.of(error);
    } on Exception catch (error, stack) {
      logger.error('Recherche de lots impossible', error: error, stack: stack);
      if (generation != _generation) return;
      _failure = AsyncViewModel.genericFailure;
    } finally {
      if (generation == _generation) {
        _loading = false;
        _notify();
      }
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
