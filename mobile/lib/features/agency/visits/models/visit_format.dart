import 'package:intl/intl.dart';

import '../../../../core/utils/formatters.dart';
import 'visit_status.dart';

abstract final class VisitFormat() {
  static String dayHeading(DateTime day, {required DateTime today}) {
    final pattern = day.year == today.year ? 'EEEE d MMMM' : 'EEEE d MMMM y';
    final text = DateFormat(pattern, Formatters.locale).format(day);
    return '${text[0].toUpperCase()}${text.substring(1)}';
  }

  static String dayLong(DateTime day) {
    final text = DateFormat('EEEE d MMMM y', Formatters.locale).format(day);
    return '${text[0].toUpperCase()}${text.substring(1)}';
  }

  static String dayShort(DateTime day) =>
      DateFormat('EEE d MMM', Formatters.locale).format(day);

  static String timeRange(String? start, int? minutes) {
    if (start == null) return 'Journée entière';
    if (minutes == null) return start;
    final parts = start.split(':');
    final hours = int.tryParse(parts.first);
    final mins = parts.length == 2 ? int.tryParse(parts[1]) : null;
    if (hours == null || mins == null) return start;
    final end = hours * 60 + mins + minutes;
    if (end >= 24 * 60) return '$start · ${VisitChoices.duration(minutes)}';
    final endText =
        '${(end ~/ 60).toString().padLeft(2, '0')}:'
        '${(end % 60).toString().padLeft(2, '0')}';
    return '$start – $endText';
  }

  static String time(int hour, int minute) =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}
