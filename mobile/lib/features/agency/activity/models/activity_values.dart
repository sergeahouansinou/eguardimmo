import '../../../../core/utils/formatters.dart';

/// Lecture seule : le serveur renvoie des valeurs libres (texte, nombre,
/// booléen, objet) dans `changes` et `metadata`.
abstract final class ActivityValues() {
  static String describe(Object? value) => switch (value) {
    null => '—',
    true => 'Oui',
    false => 'Non',
    String() => value,
    num() => '$value',
    List<Object?>() => value.map(describe).join(', '),
    Map<String, Object?>() => _map(value),
    _ => '$value',
  };

  static String change(Object? value) {
    if (value is Map<String, Object?> &&
        value.containsKey('old') &&
        value.containsKey('new')) {
      return '${describe(value['old'])} → ${describe(value['new'])}';
    }
    return describe(value);
  }

  static String _map(Map<String, Object?> value) {
    final amount = value['amount'];
    final currency = value['currency'];
    if (value.length == 2 && amount is int && currency is String) {
      return Formatters.money(amount, currency: currency);
    }
    return value.entries
        .map((entry) => '${entry.key} : ${describe(entry.value)}')
        .join(', ');
  }
}
