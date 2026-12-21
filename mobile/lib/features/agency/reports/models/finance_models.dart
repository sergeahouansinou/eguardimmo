import '../../../../core/models/money.dart';
import '../../../../core/utils/json_reader.dart';

class const FinanceMonth({
  required final String month,
  required final Money rent,
  required final Money charges,
  required final Money fees,
  required final Money revenue,
  required final Money expenses,
  required final Money financing,
  required final Money netBeforeFinancing,
  required final Money netAfterFinancing,
}) {
  factory FinanceMonth.fromJson(Map<String, Object?> json) {
    final revenue = Json.child(json, 'revenue');
    return FinanceMonth(
      month: Json.string(json, 'month'),
      rent: Money.fromJson(revenue, 'rent'),
      charges: Money.fromJson(revenue, 'charges'),
      fees: Money.fromJson(revenue, 'fees'),
      revenue: Money.fromJson(revenue, 'total'),
      expenses: Money.fromJson(Json.child(json, 'expenses'), 'total'),
      financing: Money.fromJson(Json.child(json, 'financing'), 'total'),
      netBeforeFinancing: Money.fromJson(json, 'net_before_financing'),
      netAfterFinancing: Money.fromJson(json, 'net_after_financing'),
    );
  }

  DateTime get start {
    final parts = month.split('-');
    return DateTime(int.parse(parts[0]), int.parse(parts[1]));
  }
}

class const FinanceUnitFigures({
  required final Money revenue,
  required final Money expenses,
  final String? unitId,
  final String? reference,
  final String? propertyName,
}) {
  factory FinanceUnitFigures.fromJson(Map<String, Object?> json) =>
      FinanceUnitFigures(
        unitId: Json.stringOrNull(json, 'unit_id'),
        reference: Json.stringOrNull(json, 'unit_reference'),
        propertyName: Json.stringOrNull(json, 'property_name'),
        revenue: Money.fromJson(json, 'revenue'),
        expenses: Money.fromJson(json, 'expenses'),
      );

  String get label => reference ?? 'Sans lot';
}

class const FinanceRevenueExpenses({
  required final String currency,
  required final List<FinanceMonth> months,
  required final List<FinanceUnitFigures> units,
  required final Money revenue,
  required final Money expenses,
  required final Money financing,
  required final Money netBeforeFinancing,
  required final Money netAfterFinancing,
}) {
  factory FinanceRevenueExpenses.fromJson(Map<String, Object?> json) {
    final totals = Json.child(json, 'totals');
    return FinanceRevenueExpenses(
      currency: Json.string(json, 'currency'),
      months: [
        for (final entry in Json.list(json['months'], 'months'))
          FinanceMonth.fromJson(Json.object(entry, 'mois')),
      ],
      units: [
        for (final entry in Json.list(json['units'], 'units'))
          FinanceUnitFigures.fromJson(Json.object(entry, 'lot')),
      ],
      revenue: Money.fromJson(totals, 'revenue'),
      expenses: Money.fromJson(totals, 'expenses'),
      financing: Money.fromJson(totals, 'financing'),
      netBeforeFinancing: Money.fromJson(totals, 'net_before_financing'),
      netAfterFinancing: Money.fromJson(totals, 'net_after_financing'),
    );
  }
}

enum OccupancyState(final String key, final String label) {
  occupied('occupied', 'Occupé'),
  notice('notice', 'Préavis'),
  vacant('vacant', 'Vacant');

  static OccupancyState read(Map<String, Object?> json, String key) {
    final value = Json.string(json, key);
    for (final state in values) {
      if (state.key == value) return state;
    }
    throw FormatException('« $key » : état d’occupation inconnu « $value »');
  }
}

class const OccupancyCell({
  required final String month,
  required final OccupancyState state,
  required final int occupiedDays,
  required final int days,
}) {
  factory OccupancyCell.fromJson(Map<String, Object?> json) => OccupancyCell(
    month: Json.string(json, 'month'),
    state: OccupancyState.read(json, 'state'),
    occupiedDays: Json.integer(json, 'occupied_days'),
    days: Json.integer(json, 'days'),
  );
}

class const OccupancyUnit({
  required final List<OccupancyCell> months,
  final String? reference,
  final String? propertyName,
}) {
  factory OccupancyUnit.fromJson(Map<String, Object?> json) => OccupancyUnit(
    reference: Json.stringOrNull(json, 'unit_reference'),
    propertyName: Json.stringOrNull(json, 'property_name'),
    months: [
      for (final entry in Json.list(json['months'], 'months'))
        OccupancyCell.fromJson(Json.object(entry, 'mois')),
    ],
  );

  String get label => reference ?? 'Lot';
}

class const OccupancySummary({
  required final String month,
  required final int occupied,
  required final int notice,
  required final int vacant,
  final int? rateBp,
}) {
  factory OccupancySummary.fromJson(Map<String, Object?> json) =>
      OccupancySummary(
        month: Json.string(json, 'month'),
        occupied: Json.integer(json, 'occupied'),
        notice: Json.integer(json, 'notice'),
        vacant: Json.integer(json, 'vacant'),
        rateBp: Json.integerOrNull(json, 'occupancy_rate_bp'),
      );
}

class const FinanceOccupancy({
  required final List<OccupancyUnit> units,
  required final List<OccupancySummary> summary,
}) {
  factory FinanceOccupancy.fromJson(Map<String, Object?> json) =>
      FinanceOccupancy(
        units: [
          for (final entry in Json.list(json['units'], 'units'))
            OccupancyUnit.fromJson(Json.object(entry, 'lot')),
        ],
        summary: [
          for (final entry in Json.list(json['summary'], 'summary'))
            OccupancySummary.fromJson(Json.object(entry, 'synthèse')),
        ],
      );
}

enum AgingBucketKey(final String key, final String label) {
  upTo30('0_30', '0 à 30 jours'),
  upTo60('31_60', '31 à 60 jours'),
  upTo90('61_90', '61 à 90 jours'),
  over90('over_90', 'Plus de 90 jours');

  static AgingBucketKey read(Map<String, Object?> json, String key) {
    final value = Json.string(json, key);
    for (final bucket in values) {
      if (bucket.key == value) return bucket;
    }
    throw FormatException('« $key » : tranche inconnue « $value »');
  }
}

class const AgingBucket({
  required final AgingBucketKey bucket,
  required final Money amount,
  required final int count,
}) {
  factory AgingBucket.fromJson(Map<String, Object?> json) => AgingBucket(
    bucket: AgingBucketKey.read(json, 'bucket'),
    amount: Money.fromJson(json, 'amount'),
    count: Json.integer(json, 'count'),
  );
}

class const FinanceAging({
  required final DateTime asOf,
  required final List<AgingBucket> buckets,
  required final Money total,
  required final int count,
}) {
  factory FinanceAging.fromJson(Map<String, Object?> json) => FinanceAging(
    asOf: Json.day(json, 'as_of'),
    buckets: [
      for (final entry in Json.list(json['buckets'], 'buckets'))
        AgingBucket.fromJson(Json.object(entry, 'tranche')),
    ],
    total: Money.fromJson(json, 'total'),
    count: Json.integer(json, 'count'),
  );
}
