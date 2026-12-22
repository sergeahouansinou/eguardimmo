import '../../../../core/utils/formatters.dart';
import 'report_format.dart';

/// Période des chiffres du hub Rapports : le mois en cours et les mois qui le
/// précèdent. Les bornes viennent de la date du jour de l'horloge applicative.
enum HubPeriod(final String label, final int months) {
  month('Mois', 1),
  quarter('3 mois', 3),
  year('12 mois', 12);

  ({DateTime start, DateTime end}) bounds(DateTime today) => (
    start: DateTime(today.year, today.month - months + 1),
    end: DateTime(today.year, today.month + 1, 0),
  );

  ({String from, String to}) range(DateTime today) {
    final period = bounds(today);
    return (
      from: Formatters.isoDate(period.start),
      to: Formatters.isoDate(period.end),
    );
  }

  String describe(DateTime today) {
    final period = bounds(today);
    if (months == 1) return ReportFormat.monthYear(period.end);
    if (period.start.year == period.end.year) {
      return '${ReportFormat.monthName(period.start)} – '
          '${ReportFormat.monthName(period.end).toLowerCase()} ${period.end.year}';
    }
    return '${ReportFormat.monthYear(period.start)} – '
        '${ReportFormat.monthYear(period.end).toLowerCase()}';
  }
}
