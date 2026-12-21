import 'package:intl/intl.dart';

import '../../../../core/utils/formatters.dart';

enum AgendaScope(final String label) {
  day('Jour'),
  week('Semaine'),
  month('Mois'),
}

/// Période affichée, semi-ouverte [from, to) : le serveur limite une fenêtre
/// d'agenda à 62 jours, un mois n'en compte jamais plus de 31.
class const AgendaPeriod({
  required final AgendaScope scope,
  required final DateTime from,
  required final DateTime to,
}) {
  factory AgendaPeriod.around(AgendaScope scope, DateTime anchor) {
    final day = DateTime(anchor.year, anchor.month, anchor.day);
    return switch (scope) {
      AgendaScope.day => AgendaPeriod(
        scope: scope,
        from: day,
        to: DateTime(day.year, day.month, day.day + 1),
      ),
      AgendaScope.week => () {
        final monday = DateTime(
          day.year,
          day.month,
          day.day - (day.weekday - DateTime.monday),
        );
        return AgendaPeriod(
          scope: scope,
          from: monday,
          to: DateTime(monday.year, monday.month, monday.day + 7),
        );
      }(),
      AgendaScope.month => AgendaPeriod(
        scope: scope,
        from: DateTime(day.year, day.month),
        to: DateTime(day.year, day.month + 1),
      ),
    };
  }

  /// Période voisine : [steps] jours, semaines ou mois plus tard (ou plus tôt).
  AgendaPeriod shifted(int steps) => AgendaPeriod.around(scope, switch (scope) {
    AgendaScope.day => DateTime(from.year, from.month, from.day + steps),
    AgendaScope.week => DateTime(from.year, from.month, from.day + 7 * steps),
    AgendaScope.month => DateTime(from.year, from.month + steps),
  });

  bool contains(DateTime day) => !day.isBefore(from) && day.isBefore(to);

  List<DateTime> get days => [
    for (var d = from; d.isBefore(to); d = DateTime(d.year, d.month, d.day + 1))
      d,
  ];

  String get label => switch (scope) {
    AgendaScope.day => _capitalized(
      DateFormat('EEEE d MMMM yyyy', Formatters.locale).format(from),
    ),
    AgendaScope.week => Formatters.dateRange(
      from,
      DateTime(to.year, to.month, to.day - 1),
    ),
    AgendaScope.month => Formatters.monthYear(from),
  };

  static String _capitalized(String text) =>
      '${text[0].toUpperCase()}${text.substring(1)}';
}
