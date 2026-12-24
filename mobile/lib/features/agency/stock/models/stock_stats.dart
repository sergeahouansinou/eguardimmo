import '../../../../core/utils/json_reader.dart';
import 'stock_category.dart';

class const CategoryCount({
  required final StockCategory category,
  required final int count,
}) {}

class const TopConsumed({
  required final String itemId,
  required final String name,
  required final int quantity,
}) {}

class const LowItem({
  required final String itemId,
  required final String name,
  required final int quantity,
  required final int minQuantity,
}) {}

class const StockStats({
  required final int total,
  required final int active,
  required final int low,
  required final int valueMinor,
  required final String currency,
  required final List<CategoryCount> byCategory,
  required final List<TopConsumed> topConsumed,
  required final List<LowItem> lows,
}) {
  factory StockStats.fromJson(Map<String, Object?> json) => StockStats(
    total: Json.integer(json, 'total'),
    active: Json.integer(json, 'active'),
    low: Json.integer(json, 'low'),
    valueMinor: Json.integer(json, 'value_minor'),
    currency: Json.string(json, 'currency'),
    byCategory: [
      for (final entry in Json.list(json['by_category'], 'by_category'))
        _category(Json.object(entry, 'by_category')),
    ],
    topConsumed: [
      for (final entry in Json.list(json['top_consumed'], 'top_consumed'))
        _top(Json.object(entry, 'top_consumed')),
    ],
    lows: [
      for (final entry in Json.list(json['lows'], 'lows'))
        _low(Json.object(entry, 'lows')),
    ],
  );

  static CategoryCount _category(Map<String, Object?> json) => CategoryCount(
    category: StockCategory.parse(Json.string(json, 'category')),
    count: Json.integer(json, 'count'),
  );

  static TopConsumed _top(Map<String, Object?> json) => TopConsumed(
    itemId: Json.string(json, 'item_id'),
    name: Json.string(json, 'name'),
    quantity: Json.integer(json, 'quantity'),
  );

  static LowItem _low(Map<String, Object?> json) => LowItem(
    itemId: Json.string(json, 'item_id'),
    name: Json.string(json, 'name'),
    quantity: Json.integer(json, 'quantity'),
    minQuantity: Json.integer(json, 'min_quantity'),
  );

  int countOf(StockCategory category) {
    for (final entry in byCategory) {
      if (entry.category == category) return entry.count;
    }
    return 0;
  }
}
