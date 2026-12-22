import 'package:intl/intl.dart';

import '../../../core/models/money.dart';
import '../../../core/utils/formatters.dart';

abstract final class FinanceFormat() {
  static String dayMonth(DateTime date) =>
      DateFormat('d MMM', Formatters.locale).format(date);

  static String fullDate(DateTime date) =>
      DateFormat('d MMM yyyy', Formatters.locale).format(date);

  static String longDate(DateTime date) =>
      DateFormat('d MMMM yyyy', Formatters.locale).format(date);

  static String month(DateTime date) =>
      DateFormat('MMMM yyyy', Formatters.locale).format(date);

  static String periodText(DateTime start, DateTime end) {
    final from = start.year == end.year ? dayMonth(start) : fullDate(start);
    return 'Du $from au ${fullDate(end)}';
  }

  static String minus(Money amount) => '−${amount.text}';

  static String outflow(Money amount) =>
      amount.isZero ? amount.text : minus(amount);

  static String plus(Money amount) =>
      amount.isZero ? amount.text : '+${amount.text}';
}
