import 'package:intl/intl.dart';

import '../../../../core/models/money.dart';
import '../../../../core/utils/amount_input.dart';
import '../../../../core/utils/formatters.dart';

/// Dates et libellés des écrans de réservations, tels que la planche les écrit.
abstract final class ReservationFormat() {
  static const locale = Formatters.locale;

  static DateTime dayOf(DateTime moment) =>
      DateTime(moment.year, moment.month, moment.day);

  static String isoDay(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  /// « 22 nov. »
  static String shortDay(DateTime day) =>
      DateFormat('d MMM', locale).format(day);

  /// « dim. 6 déc. 2026 »
  static String fullDay(DateTime day) =>
      DateFormat('EEE d MMM y', locale).format(day);

  /// « 12 nov. 2026 »
  static String dayYear(DateTime day) =>
      DateFormat('d MMM y', locale).format(day);

  /// « 12 nov. 2026 » d'un instant, à l'heure locale.
  static String momentYear(DateTime moment) => dayYear(moment.toLocal());

  /// « dim. 22 nov. »
  static String weekdayDay(DateTime day) =>
      DateFormat('EEE d MMM', locale).format(day);

  /// « 23 nov. 2026 à 23:59 »
  static String dayYearTime(DateTime moment) =>
      DateFormat("d MMM y 'à' HH:mm", locale).format(moment.toLocal());

  static String nights(int count) => '$count nuit${count > 1 ? 's' : ''}';

  static String guests(int count) => '$count voyageur${count > 1 ? 's' : ''}';

  static String people(int count) => '$count personne${count > 1 ? 's' : ''}';

  static String stays(int count) => '$count séjour${count > 1 ? 's' : ''}';

  /// Pourcentage entier du taux de frais, en centièmes de pour cent (800 → « 8 »).
  static String percent(int basisPoints) {
    final whole = basisPoints ~/ 100;
    final rest = basisPoints % 100;
    if (rest == 0) return '$whole';
    return NumberFormat('0.##', locale).format(basisPoints / 100);
  }

  /// « 150 » pour un montant rond, « 120,50 » sinon : texte de la saisie du prix.
  static String priceInput(Money price) {
    final factor = Formatters.decimalsFor(price.currency) == 0 ? 1 : 100;
    return price.minor % factor == 0
        ? '${price.minor ~/ factor}'
        : AmountInput.editable(price.minor, price.currency);
  }

  static String currencySymbol(String currency) => NumberFormat.simpleCurrency(
    locale: locale,
    name: currency,
  ).currencySymbol;

  /// « nov. 2026 »
  static String monthYearShort(DateTime day) =>
      DateFormat('MMM y', locale).format(day);

  /// « dd/MM/yyyy » : valeur d'un champ de date.
  static String numericDay(DateTime day) =>
      DateFormat('dd/MM/y', locale).format(day);
}
