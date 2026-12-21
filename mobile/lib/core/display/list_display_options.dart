import 'package:flutter/material.dart';

enum DisplayMode(final String key, final String label, final IconData icon) {
  list('list', 'Liste', Icons.view_agenda_outlined),
  compact('compact', 'Compact', Icons.view_headline_rounded),
  cards('cards', 'Cartes', Icons.grid_view_rounded);

  static DisplayMode? named(Object? key) {
    for (final mode in values) {
      if (mode.key == key) return mode;
    }
    return null;
  }
}

class const SortOption<T>({
  required final String id,
  required final String label,
  required final int Function(T a, T b) compare,
  final String ascendingLabel = 'Croissant',
  final String descendingLabel = 'Décroissant',
}) {}

class const FilterChoice({
  required final String value,
  required final String label,
}) {}

/// Filtre à choix unique ; sans choix, tout est affiché.
class const FilterOption<T>({
  required final String id,
  required final String label,
  required final List<FilterChoice> choices,
  required final bool Function(T item, String value) matches,
}) {}

/// Ce qu'un écran de liste permet de modifier : modes d'affichage, tris,
/// filtres et recherche. [searchText] donne les textes de l'élément dans
/// lesquels chercher ; sans lui, pas de recherche.
class const ListDisplaySpec<T>({
  required final String screenId,
  required final List<SortOption<T>> sorts,
  final List<DisplayMode> modes = const [
    DisplayMode.list,
    DisplayMode.compact,
    DisplayMode.cards,
  ],
  final DisplayMode defaultMode = DisplayMode.list,
  final bool defaultAscending = true,
  final List<FilterOption<T>> filters = const [],
  final Iterable<String?> Function(T item)? searchText,
  final String searchHint = 'Rechercher',
}) {
  static String fold(String text) {
    const from = 'àâäáãåçéèêëíìîïñóòôöõúùûüýÿœæ';
    const to = 'aaaaaaceeeeiiiinooooouuuuyyoa';
    final lower = text.toLowerCase();
    final out = StringBuffer();
    for (final unit in lower.runes) {
      final char = String.fromCharCode(unit);
      final index = from.indexOf(char);
      out.write(index < 0 ? char : to[index]);
    }
    return out.toString();
  }

  ListDisplayOptions get defaults => ListDisplayOptions(
    mode: defaultMode,
    sortId: sorts.first.id,
    ascending: defaultAscending,
  );

  SortOption<T> sortOf(String id) =>
      sorts.firstWhere((s) => s.id == id, orElse: () => sorts.first);

  List<T> apply(List<T> items, ListDisplayOptions options) {
    final terms = fold(options.query.trim()).split(RegExp(r'\s+'))
      ..removeWhere((t) => t.isEmpty);
    final active = [
      for (final filter in filters)
        if (options.filters[filter.id] case final value?) (filter, value),
    ];
    final kept = [
      for (final item in items)
        if (active.every((f) => f.$1.matches(item, f.$2)) &&
            _matchesSearch(item, terms))
          item,
    ];
    final compare = sortOf(options.sortId).compare;
    final order = [for (var i = 0; i < kept.length; i++) (i, kept[i])]
      ..sort((a, b) {
        final result = compare(a.$2, b.$2);
        return result != 0
            ? (options.ascending ? result : -result)
            : a.$1 - b.$1;
      });
    return [for (final entry in order) entry.$2];
  }

  bool _matchesSearch(T item, List<String> terms) {
    final text = searchText;
    if (terms.isEmpty || text == null) return true;
    final haystack = fold(text(item).whereType<String>().join(' '));
    return terms.every(haystack.contains);
  }

  int activeCount(ListDisplayOptions options) =>
      options.filters.length +
      (options.mode != defaultMode ? 1 : 0) +
      (options.sortId != sorts.first.id || options.ascending != defaultAscending
          ? 1
          : 0);
}

/// Choix de l'utilisateur pour une liste ; seuls le mode, le tri et les
/// filtres sont conservés d'une visite à l'autre, jamais la recherche.
class const ListDisplayOptions({
  required final DisplayMode mode,
  required final String sortId,
  required final bool ascending,
  final Map<String, String> filters = const {},
  final String query = '',
}) {
  ListDisplayOptions copyWith({
    DisplayMode? mode,
    String? sortId,
    bool? ascending,
    Map<String, String>? filters,
    String? query,
  }) => ListDisplayOptions(
    mode: mode ?? this.mode,
    sortId: sortId ?? this.sortId,
    ascending: ascending ?? this.ascending,
    filters: filters ?? this.filters,
    query: query ?? this.query,
  );

  Map<String, Object?> toJson() => {
    'mode': mode.key,
    'sort': sortId,
    'ascending': ascending,
    'filters': filters,
  };

  /// Relit un choix enregistré en écartant tout ce que l'écran ne propose
  /// plus (mode retiré, tri ou filtre supprimé, valeur inconnue).
  static ListDisplayOptions fromJson(
    Map<String, Object?> json,
    ListDisplaySpec<Object?> spec,
  ) {
    final defaults = spec.defaults;
    final mode = DisplayMode.named(json['mode']);
    final sort = json['sort'];
    final saved = json['filters'];
    final filters = <String, String>{};
    if (saved is Map<String, Object?>) {
      for (final filter in spec.filters) {
        final value = saved[filter.id];
        if (value is String && filter.choices.any((c) => c.value == value)) {
          filters[filter.id] = value;
        }
      }
    }
    return ListDisplayOptions(
      mode: mode != null && spec.modes.contains(mode) ? mode : defaults.mode,
      sortId: sort is String && spec.sorts.any((s) => s.id == sort)
          ? sort
          : defaults.sortId,
      ascending: json['ascending'] is bool
          ? json['ascending']! as bool
          : defaults.ascending,
      filters: filters,
    );
  }
}
