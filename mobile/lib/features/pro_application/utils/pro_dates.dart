import 'package:intl/intl.dart';

import '../../../core/utils/formatters.dart';

abstract final class ProDates() {
  /// « 22 nov. 2026 à 09 h 41 », à l'heure de l'appareil.
  static String sent(DateTime value) => DateFormat(
    "d MMM yyyy 'à' HH 'h' mm",
    Formatters.locale,
  ).format(value.toLocal());

  /// « 23 nov. 2026 ».
  static String day(DateTime value) =>
      DateFormat('d MMM yyyy', Formatters.locale).format(value.toLocal());
}
