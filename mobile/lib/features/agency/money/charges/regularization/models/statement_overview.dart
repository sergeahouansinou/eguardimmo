import '../../../../../../core/models/money.dart';
import '../../../../../../core/utils/json_reader.dart';
import '../../common/models/charges_enums.dart';

enum StatementState(final String key, final String label) {
  draft('draft', 'Brouillon'),
  sent('sent', 'Émis'),
  settled('settled', 'Soldé');

  static StatementState parse(String key) =>
      byKey(values, (v) => v.key, key, 'État de décompte');
}

class const StatementRow({
  required final String id,
  required final String exerciseId,
  required final String? number,
  required final String? leaseReference,
  required final String? tenantName,
  required final String? unitReference,
  required final String? propertyName,
  required final DateTime periodStart,
  required final DateTime periodEnd,
  required final Money provisions,
  required final Money actual,
  required final Money balance,
  required final StatementState state,
  required final StatementStatus status,
  required final StatementSettlement? settlement,
}) {
  factory StatementRow.fromJson(Map<String, Object?> json) {
    final lease = Json.child(json, 'lease');
    final tenant = Json.childOrNull(json, 'tenant');
    final unit = Json.childOrNull(json, 'unit');
    final period = Json.child(json, 'period');
    final settlement = Json.stringOrNull(json, 'settlement');
    return StatementRow(
      id: Json.string(json, 'id'),
      exerciseId: Json.string(json, 'exercise_id'),
      number: Json.stringOrNull(json, 'number'),
      leaseReference: Json.stringOrNull(lease, 'reference'),
      tenantName: tenant == null ? null : Json.stringOrNull(tenant, 'name'),
      unitReference: unit == null ? null : Json.stringOrNull(unit, 'reference'),
      propertyName: Json.stringOrNull(Json.child(json, 'property'), 'name'),
      periodStart: Json.day(period, 'start'),
      periodEnd: Json.day(period, 'end'),
      provisions: Money.fromJson(json, 'provisions'),
      actual: Money.fromJson(json, 'actual'),
      balance: Money.fromJson(json, 'balance'),
      state: StatementState.parse(Json.string(json, 'state')),
      status: StatementStatus.parse(Json.string(json, 'status')),
      settlement: settlement == null
          ? null
          : StatementSettlement.parse(settlement),
    );
  }

  String get title => tenantName ?? leaseReference ?? 'Locataire non renseigné';
}

class const CountedAmount(final Money amount, final int count) {
  factory CountedAmount.fromJson(Map<String, Object?> json, String key) {
    final child = Json.child(json, key);
    return CountedAmount(
      Money.fromJson(child, 'amount'),
      Json.integer(child, 'count'),
    );
  }
}

class const StatementKpis({
  required final int count,
  required final int sent,
  required final int settled,
  required final CountedAmount toClaim,
  required final CountedAmount toRefund,
  required final int drafts,
  required final List<String> draftUnits,
}) {
  factory StatementKpis.fromJson(Map<String, Object?> json) {
    final statements = Json.child(json, 'statements');
    final drafts = Json.child(json, 'drafts');
    return StatementKpis(
      count: Json.integer(statements, 'count'),
      sent: Json.integer(statements, 'sent'),
      settled: Json.integer(statements, 'settled'),
      toClaim: CountedAmount.fromJson(json, 'to_claim'),
      toRefund: CountedAmount.fromJson(json, 'to_refund'),
      drafts: Json.integer(drafts, 'count'),
      draftUnits: Json.strings(drafts, 'units'),
    );
  }
}

class const OverviewChoice(final String id, final String label) {
  factory OverviewChoice.fromJson(Map<String, Object?> json) =>
      OverviewChoice(Json.string(json, 'id'), Json.string(json, 'label'));
}

class const StatementsOverview({
  required final List<StatementRow> rows,
  required final int page,
  required final int lastPage,
  required final int total,
  required final int year,
  required final List<int> years,
  required final Map<String, int> tabs,
  required final StatementKpis kpis,
  required final List<OverviewChoice> properties,
}) {
  factory StatementsOverview.fromJson(Object? body) {
    final root = Json.object(body, 'décomptes');
    final meta = Json.child(root, 'meta');
    final tabs = Json.child(meta, 'tabs');
    return StatementsOverview(
      rows: [
        for (final entry in Json.dataList(root, 'décomptes'))
          StatementRow.fromJson(Json.object(entry, 'décompte')),
      ],
      page: Json.integer(meta, 'page'),
      lastPage: Json.integer(meta, 'last_page'),
      total: Json.integer(meta, 'total'),
      year: Json.integer(meta, 'year'),
      years: [
        for (final year in Json.list(meta['years'], 'années'))
          if (year is int) year else throw const FormatException('année'),
      ],
      tabs: {for (final key in tabs.keys) key: Json.integer(tabs, key)},
      kpis: StatementKpis.fromJson(Json.child(meta, 'kpis')),
      properties: [
        for (final entry in Json.list(
          Json.child(meta, 'choices')['properties'],
          'biens',
        ))
          OverviewChoice.fromJson(Json.object(entry, 'bien')),
      ],
    );
  }

  bool get hasMore => page < lastPage;

  StatementsOverview appended(StatementsOverview next) => StatementsOverview(
    rows: [...rows, ...next.rows],
    page: next.page,
    lastPage: next.lastPage,
    total: next.total,
    year: next.year,
    years: next.years,
    tabs: next.tabs,
    kpis: next.kpis,
    properties: next.properties,
  );
}
