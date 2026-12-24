import 'package:intl/intl.dart';

import '../../../core/utils/formatters.dart';

abstract final class InvitationDates() {
  /// « Expire dans 6 jours », « Expire dans 5 h » sous un jour,
  /// « Expirée le 15 nov. 2026 » une fois la date passée.
  static String validity(
    DateTime expiresAt, {
    required bool expired,
    required DateTime now,
  }) {
    if (expired) {
      return 'Expirée le ${DateFormat('d MMM yyyy', Formatters.locale).format(expiresAt.toLocal())}';
    }
    final left = expiresAt.difference(now);
    if (left.inDays >= 1) {
      final days = left.inDays;
      return 'Expire dans $days ${days > 1 ? 'jours' : 'jour'}';
    }
    final hours = left.inHours < 1 ? 1 : left.inHours;
    return 'Expire dans $hours h';
  }
}
