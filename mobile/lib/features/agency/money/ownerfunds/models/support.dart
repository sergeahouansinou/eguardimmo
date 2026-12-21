import '../../../../../core/services/api_exception.dart';
import '../../../../../core/utils/api_error_text.dart';

/// Exécute une écriture sensible derrière la preuve d'identité de l'écran
/// (`ReauthGuard.runWrite`) : lève `ReauthDeclined` si l'utilisateur renonce.
typedef ReauthRunner = Future<void> Function(Future<void> Function() action);

/// Lecture secondaire : sa panne est affichée par l'écran (`error`), elle ne
/// bloque pas la lecture principale et n'est jamais transformée en résultat.
class const Tolerant<T>({final T? value, final String? error}) {
  static Future<Tolerant<T>> capture<T>(Future<T> Function() read) async {
    try {
      return Tolerant(value: await read());
    } on ApiException catch (failure) {
      if (failure.cancelled) rethrow;
      return Tolerant(error: ApiErrorText.of(failure));
    }
  }
}

/// Mois `AAAA-MM` d'une date (clé des API de fonds de tiers).
String monthKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}';

/// Les [count] derniers mois, du plus récent au plus ancien, en partant du
/// mois de [from] (inclus).
List<String> recentMonths(DateTime from, int count) => [
  for (var i = 0; i < count; i++) monthKey(DateTime(from.year, from.month - i)),
];

String monthLabel(String key) {
  const names = [
    'janvier',
    'février',
    'mars',
    'avril',
    'mai',
    'juin',
    'juillet',
    'août',
    'septembre',
    'octobre',
    'novembre',
    'décembre',
  ];
  final parts = key.split('-');
  final month = int.tryParse(parts.length == 2 ? parts[1] : '');
  if (month == null || month < 1 || month > 12) return key;
  return '${names[month - 1]} ${parts[0]}';
}
