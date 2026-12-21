import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/app_logger.dart';
import 'list_display_options.dart';

/// État d'affichage d'une liste, conservé par écran dans les préférences de
/// l'appareil (`affichage.<écran>`). Une préférence illisible est ignorée :
/// l'écran retombe sur ses réglages par défaut.
class ListDisplayController<T>(
  final ListDisplaySpec<T> spec, {
  final Future<SharedPreferences> Function() _preferences =
      SharedPreferences.getInstance,
  final AppLogger _logger = const AppLogger(),
}) extends ChangeNotifier {
  late ListDisplayOptions _options = spec.defaults;
  bool _disposed = false;

  ListDisplayOptions get options => _options;
  String get _key => 'affichage.${spec.screenId}';

  bool get isCustomized => spec.activeCount(_options) > 0;

  Future<ListDisplayController<T>> load() async {
    try {
      final raw = (await _preferences()).getString(_key);
      if (raw != null) {
        final json = jsonDecode(raw);
        if (json is Map<String, Object?>) {
          _options = ListDisplayOptions.fromJson(
            json,
            spec as ListDisplaySpec<Object?>,
          ).copyWith(query: _options.query);
          _notify();
        }
      }
    } on FormatException {
      return this;
    } on Exception catch (error, stack) {
      _logger.error(
        'Préférence d’affichage illisible',
        error: error,
        stack: stack,
      );
    }
    return this;
  }

  List<T> apply(List<T> items) => spec.apply(items, _options);

  void setMode(DisplayMode mode) {
    if (spec.modes.contains(mode)) _update(_options.copyWith(mode: mode));
  }

  void setSort(String id, {bool? ascending}) {
    if (!spec.sorts.any((s) => s.id == id)) return;
    _update(
      _options.copyWith(
        sortId: id,
        ascending:
            ascending ??
            (id == _options.sortId
                ? _options.ascending
                : spec.defaultAscending),
      ),
    );
  }

  void toggleOrder() =>
      _update(_options.copyWith(ascending: !_options.ascending));

  void setFilter(String id, String? value) {
    final next = {..._options.filters};
    if (value == null) {
      next.remove(id);
    } else {
      next[id] = value;
    }
    _update(_options.copyWith(filters: next));
  }

  void setQuery(String query) {
    if (query == _options.query) return;
    _options = _options.copyWith(query: query);
    _notify();
  }

  void clearFilters() =>
      _update(_options.copyWith(filters: const {}, query: ''));

  void reset() => _update(spec.defaults.copyWith(query: _options.query));

  void _update(ListDisplayOptions next) {
    _options = next;
    _notify();
    _save();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> _save() async {
    try {
      await (await _preferences()).setString(
        _key,
        jsonEncode(_options.toJson()),
      );
    } on Exception catch (error, stack) {
      _logger.error(
        'Préférence d’affichage non enregistrée',
        error: error,
        stack: stack,
      );
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
