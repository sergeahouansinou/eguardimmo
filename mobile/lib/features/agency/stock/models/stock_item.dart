import '../../../../core/utils/json_reader.dart';
import 'stock_category.dart';

class const StockRef({required final String id, required final String name}) {
  factory StockRef.fromJson(Map<String, Object?> json) =>
      StockRef(id: Json.string(json, 'id'), name: Json.string(json, 'name'));

  static StockRef? maybe(Map<String, Object?> json, String key) {
    final child = Json.childOrNull(json, key);
    return child == null ? null : StockRef.fromJson(child);
  }
}

class const StockItem({
  required final String id,
  required final String reference,
  required final String name,
  required final StockCategory category,
  required final String unit,
  required final int quantity,
  required final int minQuantity,
  required final int unitCostMinor,
  required final String currency,
  required final int valueMinor,
  required final bool active,
  required final bool low,
  required final DateTime createdAt,
  final int? maxQuantity,
  final StockRef? supplier,
  final StockRef? property,
  final StockRef? unitRef,
  final String? location,
  final String? barcode,
  final String? notes,
  final DateTime? lastRestockAt,
}) {
  factory StockItem.fromJson(Map<String, Object?> json) => StockItem(
    id: Json.string(json, 'id'),
    reference: Json.string(json, 'reference'),
    name: Json.string(json, 'name'),
    category: StockCategory.parse(Json.string(json, 'category')),
    unit: Json.string(json, 'unit'),
    quantity: Json.integer(json, 'quantity'),
    minQuantity: Json.integer(json, 'min_quantity'),
    maxQuantity: Json.integerOrNull(json, 'max_quantity'),
    unitCostMinor: Json.integer(json, 'unit_cost_minor'),
    currency: Json.string(json, 'currency'),
    valueMinor: Json.integer(json, 'value_minor'),
    supplier: StockRef.maybe(json, 'supplier'),
    property: StockRef.maybe(json, 'property'),
    unitRef: StockRef.maybe(json, 'unit_ref'),
    location: Json.stringOrNull(json, 'location'),
    barcode: Json.stringOrNull(json, 'barcode'),
    notes: Json.stringOrNull(json, 'notes'),
    active: Json.boolean(json, 'active'),
    low: Json.boolean(json, 'low'),
    lastRestockAt: Json.dateOrNull(json, 'last_restock_at'),
    createdAt: Json.date(json, 'created_at'),
  );

  int get percent {
    final max = maxQuantity;
    if (max == null || max <= 0) return 0;
    return (quantity * 100 ~/ max).clamp(0, 100);
  }

  StockLevel get level {
    final max = maxQuantity;
    if (!active) return StockLevel.inactive;
    if (low || (max != null && max > 0 && quantity * 4 < max)) {
      return StockLevel.critical;
    }
    if (max != null && max > 0 && quantity * 2 < max) return StockLevel.medium;
    return StockLevel.healthy;
  }
}

enum StockLevel() {
  inactive,
  critical,
  medium,
  healthy,
}
