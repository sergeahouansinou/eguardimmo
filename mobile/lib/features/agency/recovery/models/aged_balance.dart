import '../../../../core/models/money.dart';
import '../../../../core/utils/json_reader.dart';
import 'debt_row.dart';

class const AgedBalanceRow({
  required final String partyId,
  required final String partyName,
  required final String leaseId,
  required final String leaseReference,
  required final Money outstanding,
  required final Map<String, Money> buckets,
  required final int daysOverdue,
  final String? unitLabel,
  final String? caseNumber,
}) {
  factory AgedBalanceRow.fromJson(Map<String, Object?> json) {
    final party = Json.child(json, 'party');
    final lease = Json.child(json, 'lease');
    final unit = Json.childOrNull(json, 'unit');
    final recoveryCase = Json.childOrNull(json, 'case');
    final buckets = Json.child(json, 'buckets');
    return AgedBalanceRow(
      partyId: Json.string(party, 'id'),
      partyName: Json.stringOrNull(party, 'name') ?? 'Locataire non renseigné',
      leaseId: Json.string(lease, 'id'),
      leaseReference: Json.stringOrNull(lease, 'reference') ?? 'Bail',
      unitLabel: unit == null ? null : DebtUnit.fromJson(unit).label,
      outstanding: Money.fromJson(json, 'outstanding'),
      buckets: {
        for (final key in buckets.keys) key: Money.fromJson(buckets, key),
      },
      daysOverdue: Json.integerOrNull(json, 'days_overdue') ?? 0,
      caseNumber: recoveryCase == null
          ? null
          : Json.string(recoveryCase, 'number'),
    );
  }
}

class const AgedBalance({
  required final DateTime asOf,
  required final Money total,
  required final int items,
  required final List<AgeBucket> buckets,
  required final Money notDue,
  required final List<AgedBalanceRow> rows,
}) {
  factory AgedBalance.fromJson(Object? body) {
    final root = Json.object(body, 'balance âgée');
    final meta = Json.child(root, 'meta');
    return AgedBalance(
      asOf: Json.day(meta, 'as_of'),
      total: Money.fromJson(meta, 'total'),
      items: Json.integer(meta, 'items'),
      notDue: Money.fromJson(meta, 'not_due'),
      buckets: [
        for (final bucket in Json.list(meta['buckets'], 'buckets'))
          AgeBucket.fromJson(Json.object(bucket, 'tranche')),
      ],
      rows: [
        for (final row in Json.dataList(root, 'balance âgée'))
          AgedBalanceRow.fromJson(Json.object(row, 'ligne')),
      ],
    );
  }
}
