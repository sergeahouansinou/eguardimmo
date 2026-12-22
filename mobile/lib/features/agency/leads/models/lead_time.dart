import 'package:intl/intl.dart';

import '../../../../core/utils/formatters.dart';

abstract final class LeadTime() {
  static String ago(DateTime created, DateTime now) {
    final then = created.toLocal();
    final elapsed = now.difference(then);
    final days = DateTime(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime(then.year, then.month, then.day)).inDays;
    if (days <= 0) {
      if (elapsed.inMinutes < 1) return 'à l’instant';
      if (elapsed.inMinutes < 60) return 'il y a ${elapsed.inMinutes} min';
      return 'il y a ${elapsed.inHours} h';
    }
    if (days == 1) return 'hier';
    if (days < 7) return 'il y a $days j';
    if (days < 30) return 'il y a ${days ~/ 7} sem.';
    return 'le ${Formatters.dateLong(then)}';
  }

  static String received(DateTime value) => DateFormat(
    "d MMM yyyy, HH 'h' mm",
    Formatters.locale,
  ).format(value.toLocal());
}
