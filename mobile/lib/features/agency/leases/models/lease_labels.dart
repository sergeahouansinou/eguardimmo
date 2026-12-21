import '../../../../core/utils/formatters.dart';

abstract final class LeaseLabels() {
  static const regimes = {
    'fr.residential.unfurnished': 'Logement vide (loi du 6 juillet 1989)',
    'fr.residential.furnished': 'Logement meublé',
    'fr.residential.mobility': 'Bail mobilité',
    'fr.common_law': 'Droit commun (parking, garage)',
  };

  static String regime(String key) => regimes[key] ?? key;

  static String yesNo(bool value) => value ? 'Oui' : 'Non';

  static String day(DateTime? date, {String empty = '—'}) =>
      date == null ? empty : Formatters.dateLong(date);

  static String months(int count) => '$count mois';

  static String dueDay(int day) => 'Le $day de chaque période';

  static String value(Object? raw) => switch (raw) {
    null => '—',
    final bool flag => yesNo(flag),
    final List<Object?> list => list.map(value).join(', '),
    final Map<String, Object?> map when map['amount'] is int =>
      Formatters.money(
        map['amount']! as int,
        currency: map['currency'] is String
            ? map['currency']! as String
            : 'EUR',
      ),
    _ => '$raw',
  };
}
