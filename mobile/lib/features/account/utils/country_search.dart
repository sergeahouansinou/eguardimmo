import '../../auth/models/auth_country.dart';

abstract final class CountrySearch() {
  static const _folds = {
    'à': 'a',
    'â': 'a',
    'ä': 'a',
    'á': 'a',
    'ã': 'a',
    'å': 'a',
    'ç': 'c',
    'è': 'e',
    'é': 'e',
    'ê': 'e',
    'ë': 'e',
    'ì': 'i',
    'í': 'i',
    'î': 'i',
    'ï': 'i',
    'ñ': 'n',
    'ò': 'o',
    'ó': 'o',
    'ô': 'o',
    'ö': 'o',
    'õ': 'o',
    'ù': 'u',
    'ú': 'u',
    'û': 'u',
    'ü': 'u',
    'ý': 'y',
    'ÿ': 'y',
    '’': "'",
  };

  static String fold(String text) {
    final lower = text.trim().toLowerCase();
    final buffer = StringBuffer();
    for (final rune in lower.runes) {
      final char = String.fromCharCode(rune);
      buffer.write(_folds[char] ?? char);
    }
    return buffer.toString();
  }

  /// Nom, indicatif et devise, sans tenir compte des accents ni de la casse.
  static List<AuthCountry> filter(List<AuthCountry> countries, String query) {
    final needle = fold(query);
    if (needle.isEmpty) return countries;
    return [
      for (final country in countries)
        if (fold('${country.name} ${country.dialCode} ${country.currency}')
            .contains(needle))
          country,
    ];
  }
}
