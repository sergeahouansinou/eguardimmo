import 'bank_enums.dart';

enum LineTab(final String label, final LineState? state, final bool suggested) {
  all('Tous', null, false),
  toMatch('À pointer', LineState.unmatched, false),
  suggestions('Suggestions', LineState.unmatched, true),
  matched('Pointées', LineState.matched, false),
  ignored('Ignorées', LineState.ignored, false),
}

enum LinePeriod(final String label, final int? months) {
  month('Ce mois', 0),
  quarter('3 mois', 2),
  all('Tout', null),
}

/// Filtres d'une liste de lignes : tous sont envoyés au serveur.
class const LineFilter({
  final LineTab tab = LineTab.toMatch,
  final Direction? direction,
  final LinePeriod period = LinePeriod.all,
  final String? accountId,
  final String? statementId,
}) {
  LineFilter copyWith({
    LineTab? tab,
    Direction? Function()? direction,
    LinePeriod? period,
    String? Function()? accountId,
  }) => LineFilter(
    tab: tab ?? this.tab,
    direction: direction == null ? this.direction : direction(),
    period: period ?? this.period,
    accountId: accountId == null ? this.accountId : accountId(),
    statementId: statementId,
  );

  int get activeCount =>
      (direction == null ? 0 : 1) +
      (period == LinePeriod.all ? 0 : 1) +
      (accountId == null ? 0 : 1);

  Map<String, Object?> query(DateTime today) {
    final months = period.months;
    final from = months == null
        ? null
        : DateTime(today.year, today.month - months);
    return {
      'state': tab.state?.key,
      'suggested': tab.suggested ? 1 : null,
      'direction': direction?.key,
      'from': from == null ? null : _day(from),
      'account_id': accountId,
      'statement_id': statementId,
    }..removeWhere((_, value) => value == null);
  }

  static String _day(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-01';
}
