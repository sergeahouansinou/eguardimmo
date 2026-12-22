import 'package:intl/intl.dart';

import '../../../core/utils/formatters.dart';

abstract final class AccountDates() {
  /// « 22 nov. 2026 · 08:14 », à l'heure de l'appareil.
  static String login(DateTime value) => DateFormat(
    'd MMM yyyy · HH:mm',
    Formatters.locale,
  ).format(value.toLocal());
}
