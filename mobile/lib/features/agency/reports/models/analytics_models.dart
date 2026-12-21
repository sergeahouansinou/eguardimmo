import '../../../../core/models/money.dart';
import '../../../../core/utils/json_reader.dart';

class const AnalyticsReletting({
  required final int count,
  final int? averageDays,
}) {
  factory AnalyticsReletting.fromJson(Map<String, Object?> json) =>
      AnalyticsReletting(
        count: Json.integer(json, 'count'),
        averageDays: Json.integerOrNull(json, 'average_days'),
      );
}

class const AnalyticsKpis({
  required final Money rentCollected,
  required final Money expenses,
  required final Money outstanding,
  required final AnalyticsReletting reletting,
  final int? rentCollectedChangeBp,
  final int? expenseRatioBp,
  final int? collectionRateBp,
}) {
  factory AnalyticsKpis.fromJson(Map<String, Object?> json) => AnalyticsKpis(
    rentCollected: Money.fromJson(json, 'rent_collected'),
    expenses: Money.fromJson(json, 'expenses'),
    outstanding: Money.fromJson(json, 'outstanding'),
    reletting: AnalyticsReletting.fromJson(Json.child(json, 'reletting')),
    rentCollectedChangeBp: Json.integerOrNull(json, 'rent_collected_change_bp'),
    expenseRatioBp: Json.integerOrNull(json, 'expense_ratio_bp'),
    collectionRateBp: Json.integerOrNull(json, 'collection_rate_bp'),
  );
}

class const AnalyticsMonth({
  required final String month,
  required final Money rentCollected,
  required final Money expenses,
}) {
  factory AnalyticsMonth.fromJson(Map<String, Object?> json) => AnalyticsMonth(
    month: Json.string(json, 'month'),
    rentCollected: Money.fromJson(json, 'rent_collected'),
    expenses: Money.fromJson(json, 'expenses'),
  );

  DateTime get start {
    final parts = month.split('-');
    return DateTime(int.parse(parts[0]), int.parse(parts[1]));
  }
}

class const AnalyticsOccupancy({
  required final int units,
  required final int occupied,
  required final int notice,
  required final int vacant,
  final int? rateBp,
}) {
  factory AnalyticsOccupancy.fromJson(Map<String, Object?> json) =>
      AnalyticsOccupancy(
        units: Json.integer(json, 'units'),
        occupied: Json.integer(json, 'occupied'),
        notice: Json.integer(json, 'notice'),
        vacant: Json.integer(json, 'vacant'),
        rateBp: Json.integerOrNull(json, 'rate_bp'),
      );
}

class const AnalyticsMandant({
  required final String id,
  required final int unitCount,
  required final Money revenue,
  required final Money expenses,
  required final Money net,
  final String? name,
}) {
  factory AnalyticsMandant.fromJson(Map<String, Object?> json) =>
      AnalyticsMandant(
        id: Json.string(json, 'mandant_id'),
        name: Json.stringOrNull(json, 'name'),
        unitCount: Json.integer(json, 'unit_count'),
        revenue: Money.fromJson(json, 'revenue'),
        expenses: Money.fromJson(json, 'expenses'),
        net: Money.fromJson(json, 'net'),
      );

  String get label => name ?? 'Mandant sans nom';
}

class const AnalyticsFacetMandant({
  required final String id,
  final String? name,
}) {
  factory AnalyticsFacetMandant.fromJson(Map<String, Object?> json) =>
      AnalyticsFacetMandant(
        id: Json.string(json, 'id'),
        name: Json.stringOrNull(json, 'name'),
      );

  String get label => name ?? 'Mandant sans nom';
}

class const AnalyticsFacetProperty({
  required final String id,
  required final String name,
  required final String city,
}) {
  factory AnalyticsFacetProperty.fromJson(Map<String, Object?> json) =>
      AnalyticsFacetProperty(
        id: Json.string(json, 'id'),
        name: Json.string(json, 'name'),
        city: Json.string(json, 'city'),
      );

  String get label => '$name · $city';
}

class const AnalyticsFacets({
  required final List<AnalyticsFacetMandant> mandants,
  required final List<AnalyticsFacetProperty> properties,
}) {
  factory AnalyticsFacets.fromJson(Map<String, Object?> json) =>
      AnalyticsFacets(
        mandants: [
          for (final entry in Json.list(json['mandants'], 'mandants'))
            AnalyticsFacetMandant.fromJson(Json.object(entry, 'mandant')),
        ],
        properties: [
          for (final entry in Json.list(json['properties'], 'properties'))
            AnalyticsFacetProperty.fromJson(Json.object(entry, 'immeuble')),
        ],
      );
}

class const AgencyAnalytics({
  required final DateTime from,
  required final DateTime to,
  required final String currency,
  required final AnalyticsKpis kpis,
  required final List<AnalyticsMonth> months,
  required final AnalyticsOccupancy occupancy,
  required final List<AnalyticsMandant> mandants,
  required final AnalyticsFacets facets,
}) {
  factory AgencyAnalytics.fromJson(Map<String, Object?> json) =>
      AgencyAnalytics(
        from: Json.day(json, 'from'),
        to: Json.day(json, 'to'),
        currency: Json.string(json, 'currency'),
        kpis: AnalyticsKpis.fromJson(Json.child(json, 'kpis')),
        months: [
          for (final entry in Json.list(json['months'], 'months'))
            AnalyticsMonth.fromJson(Json.object(entry, 'mois')),
        ],
        occupancy: AnalyticsOccupancy.fromJson(Json.child(json, 'occupancy')),
        mandants: [
          for (final entry in Json.list(json['mandants'], 'mandants'))
            AnalyticsMandant.fromJson(Json.object(entry, 'mandant')),
        ],
        facets: AnalyticsFacets.fromJson(Json.child(json, 'facets')),
      );

  bool get hasActivity =>
      occupancy.units > 0 ||
      mandants.isNotEmpty ||
      !kpis.rentCollected.isZero ||
      !kpis.expenses.isZero;
}
