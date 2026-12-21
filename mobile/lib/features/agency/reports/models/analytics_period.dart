import '../../../../core/utils/formatters.dart';

/// Période de lecture : bornes calculées à partir de la date du jour fournie
/// par l'horloge de l'application, jamais de l'horloge système en direct.
enum AnalyticsPeriod(final String label) {
  last12('12 derniers mois'),
  last6('6 derniers mois'),
  thisYear('Année en cours'),
  previousYear('Année précédente');

  ({String from, String to}) range(DateTime today) {
    final (DateTime start, DateTime end) = switch (this) {
      last12 => (
        DateTime(today.year, today.month - 11),
        DateTime(today.year, today.month + 1, 0),
      ),
      last6 => (
        DateTime(today.year, today.month - 5),
        DateTime(today.year, today.month + 1, 0),
      ),
      thisYear => (DateTime(today.year), DateTime(today.year, 12, 31)),
      previousYear => (
        DateTime(today.year - 1),
        DateTime(today.year - 1, 12, 31),
      ),
    };
    return (from: Formatters.isoDate(start), to: Formatters.isoDate(end));
  }
}
