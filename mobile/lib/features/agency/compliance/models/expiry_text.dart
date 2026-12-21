import '../../../../core/utils/formatters.dart';
import 'certificate.dart';

/// Libellés d'échéance. Les jours se comptent entre dates civiles (sans
/// heure ni fuseau) pour ne pas bouger avec l'heure d'été.
abstract final class ExpiryText() {
  static int daysUntil(DateTime expiresOn, DateTime today) => DateTime.utc(
    expiresOn.year,
    expiresOn.month,
    expiresOn.day,
  ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;

  static String relative(int days) => switch (days) {
    < -1 => 'échue depuis ${-days} jours',
    -1 => 'échue depuis 1 jour',
    0 => 'aujourd’hui',
    1 => 'demain',
    _ => 'dans $days jours',
  };

  static String remaining(int days) => switch (days) {
    < -1 => 'Échue depuis ${-days} jours',
    -1 => 'Échue depuis 1 jour',
    0 => 'Aujourd’hui',
    1 => '1 jour',
    _ => '$days jours',
  };

  static String of(Certificate certificate, DateTime today) {
    final expiresOn = certificate.expiresOn;
    if (expiresOn == null) return 'Sans échéance';
    return '${Formatters.dateLong(expiresOn)} · '
        '${relative(daysUntil(expiresOn, today))}';
  }
}
