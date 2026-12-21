import '../../../../core/utils/formatters.dart';
import 'report_enums.dart';

class const ReportPeriod({
  required final ReportPeriodKind kind,
  required final DateTime start,
  required final DateTime end,
}) {
  String get label => switch (kind) {
    ReportPeriodKind.monthly => Formatters.monthYear(start),
    ReportPeriodKind.quarterly =>
      'T${(start.month - 1) ~/ 3 + 1} ${start.year}',
    ReportPeriodKind.custom => Formatters.dateRange(start, end),
  };

  @override
  bool operator ==(Object other) =>
      other is ReportPeriod &&
      other.kind == kind &&
      other.start == start &&
      other.end == end;

  @override
  int get hashCode => Object.hash(kind, start, end);
}

/// Périodes terminées proposées à la création : le serveur refuse une période
/// qui n'est pas échue.
abstract final class ReportPeriods() {
  static const maxMonths = 12;

  static DateTime _day(DateTime moment) =>
      DateTime(moment.year, moment.month, moment.day);

  static List<ReportPeriod> lastMonths(DateTime now, {int count = 6}) {
    final today = _day(now);
    final first = DateTime(today.year, today.month);
    return [
      for (var back = 1; back <= count; back++)
        ReportPeriod(
          kind: ReportPeriodKind.monthly,
          start: DateTime(first.year, first.month - back),
          end: DateTime(first.year, first.month - back + 1, 0),
        ),
    ];
  }

  static List<ReportPeriod> lastQuarters(DateTime now, {int count = 4}) {
    final today = _day(now);
    final currentStart = DateTime(today.year, (today.month - 1) ~/ 3 * 3 + 1);
    return [
      for (var back = 1; back <= count; back++)
        ReportPeriod(
          kind: ReportPeriodKind.quarterly,
          start: DateTime(currentStart.year, currentStart.month - 3 * back),
          end: DateTime(
            currentStart.year,
            currentStart.month - 3 * (back - 1),
            0,
          ),
        ),
    ];
  }

  static ReportPeriod lastMonth(DateTime now) =>
      lastMonths(now, count: 1).first;

  static String? validate(ReportPeriod period, DateTime now) {
    final today = _day(now);
    if (period.end.isBefore(period.start)) {
      return 'La fin de la période doit suivre son début.';
    }
    if (!period.end.isBefore(today)) {
      return 'La période doit être terminée : choisissez une fin antérieure à aujourd’hui.';
    }
    final limit = DateTime(
      period.start.year,
      period.start.month + maxMonths,
      period.start.day,
    );
    if (!period.end.isBefore(limit)) {
      return 'La période ne peut pas dépasser 12 mois.';
    }
    return null;
  }

  static ReportPeriod monthContaining(DateTime day) => ReportPeriod(
    kind: ReportPeriodKind.monthly,
    start: DateTime(day.year, day.month),
    end: DateTime(day.year, day.month + 1, 0),
  );
}
