import 'package:intl/intl.dart';

import '../../../core/utils/formatters.dart';

abstract final class AccountDates() {
  /// « 22 nov. 2026 · 08:14 », à l'heure de l'appareil.
  static String login(DateTime value) => DateFormat(
    'd MMM yyyy · HH:mm',
    Formatters.locale,
  ).format(value.toLocal());

  /// « 22 nov. 2026 », à la date de l'appareil.
  static String day(DateTime value) =>
      DateFormat('d MMM yyyy', Formatters.locale).format(value.toLocal());

  /// « Actif maintenant » pour l'appareil courant, sinon « Dernière activité
  /// il y a 2 jours » (minutes, heures, jours puis mois).
  static String lastSeen(
    DateTime? value, {
    required bool current,
    required DateTime now,
  }) {
    if (current) return 'Actif maintenant';
    if (value == null) return 'Jamais utilisé';
    final age = now.difference(value);
    if (age.inMinutes < 1) return 'Dernière activité à l’instant';
    if (age.inHours < 1) {
      return 'Dernière activité il y a ${age.inMinutes} min';
    }
    if (age.inDays < 1) return 'Dernière activité il y a ${age.inHours} h';
    if (age.inDays < 30) {
      final days = age.inDays;
      return 'Dernière activité il y a $days jour${days > 1 ? 's' : ''}';
    }
    return 'Dernière activité il y a ${age.inDays ~/ 30} mois';
  }
}
