import '../../../../core/utils/path_ids.dart';
import 'movement_kind.dart';
import 'stock_category.dart';

class const ItemDraft({
  required final String name,
  required final StockCategory category,
  required final String unit,
  required final int minQuantity,
  required final int unitCostMinor,
  final int? maxQuantity,
  final String? supplierId,
  final String? propertyId,
  final String? location,
  final String? notes,
}) {
  Map<String, Object?> toBody() => {
    'name': name,
    'category': category.key,
    'unit': unit,
    'min_quantity': minQuantity,
    'max_quantity': maxQuantity,
    'unit_cost_minor': unitCostMinor,
    'supplier_id': supplierId == null ? null : PathIds.uuid(supplierId!),
    'property_id': propertyId == null ? null : PathIds.uuid(propertyId!),
    'location': location,
    'notes': notes,
  };
}

class const MovementDraft({
  required final String itemId,
  required final MovementKind kind,
  required final int quantity,
  final String? propertyId,
  final String? reason,
  final String? notes,
}) {
  Map<String, Object?> toBody() => {
    'item_id': PathIds.uuid(itemId),
    'kind': kind.key,
    'quantity': quantity,
    'property_id': propertyId == null ? null : PathIds.uuid(propertyId!),
    'reason': reason,
    'notes': notes,
  };
}
