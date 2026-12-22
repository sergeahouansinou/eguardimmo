import '../../../../core/utils/json_reader.dart';
import 'movement_kind.dart';
import 'stock_item.dart';

class const StockMovement({
  required final String id,
  required final String itemId,
  required final String itemName,
  required final String itemUnit,
  required final MovementKind kind,
  required final int quantity,
  required final int quantityBefore,
  required final int quantityAfter,
  required final String actorName,
  required final DateTime createdAt,
  final String? reason,
  final String? notes,
  final StockRef? property,
}) {
  factory StockMovement.fromJson(Map<String, Object?> json) {
    final item = Json.child(json, 'item');
    return StockMovement(
      id: Json.string(json, 'id'),
      itemId: Json.string(item, 'id'),
      itemName: Json.string(item, 'name'),
      itemUnit: Json.string(item, 'unit'),
      kind: MovementKind.parse(Json.string(json, 'kind')),
      quantity: Json.integer(json, 'quantity'),
      quantityBefore: Json.integer(json, 'quantity_before'),
      quantityAfter: Json.integer(json, 'quantity_after'),
      reason: Json.stringOrNull(json, 'reason'),
      notes: Json.stringOrNull(json, 'notes'),
      property: StockRef.maybe(json, 'property'),
      actorName: Json.string(Json.child(json, 'actor'), 'name'),
      createdAt: Json.date(json, 'created_at'),
    );
  }
}
