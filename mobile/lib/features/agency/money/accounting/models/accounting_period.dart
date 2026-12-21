import '../../../../../core/utils/json_reader.dart';

class const AccountingPeriod({
  required final String id,
  required final DateTime start,
  required final DateTime endExclusive,
  required final DateTime closedAt,
}) {
  factory AccountingPeriod.fromJson(Map<String, Object?> json) =>
      AccountingPeriod(
        id: Json.string(json, 'id'),
        start: Json.day(json, 'period_start'),
        endExclusive: Json.day(json, 'period_end_exclusive'),
        closedAt: Json.date(json, 'closed_at'),
      );

  int get year => start.year;

  int get month => start.month;
}
