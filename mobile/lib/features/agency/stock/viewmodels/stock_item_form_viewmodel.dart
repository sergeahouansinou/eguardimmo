import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../forms/field_errors.dart';
import '../../properties/services/catalog_service.dart';
import '../models/stock_drafts.dart';
import '../models/stock_item.dart';
import '../services/stock_service.dart';

class const ItemFormData({
  required final String currency,
  final StockItem? item,
}) {}

class StockItemFormViewModel(
  final StockService _service,
  final CatalogService _catalog,
  final String organization, {
  final String? itemId,
  super.logger,
}) extends AsyncViewModel<ItemFormData> with IdempotentWrites<ItemFormData> {
  static const rangeKey = 'min_quantity';

  FieldErrors errors = FieldErrors.none;
  String? error;

  bool get isEdition => itemId != null;

  @override
  Future<ItemFormData> fetch() async {
    final id = itemId;
    final item = id == null ? null : await _service.item(organization, id);
    return ItemFormData(
      currency: item?.currency ?? await _catalog.currency(organization),
      item: item,
    );
  }

  Future<String?> submit(ItemDraft draft) async {
    errors = FieldErrors.none;
    error = null;
    final id = itemId;
    String? savedId;
    String? code;
    final result = await write('${id ?? 'new'}:${draft.toBody()}', (key) async {
      try {
        final saved = id == null
            ? await _service.createItem(
                organization,
                draft,
                idempotencyKey: key,
              )
            : await _service.updateItem(organization, id, draft);
        savedId = saved.id;
      } on ApiException catch (failure) {
        code = failure.code;
        rethrow;
      }
    });
    if (result is WriteRefused) {
      if (result.fieldErrors.isNotEmpty) {
        errors = FieldErrors(result.fieldErrors);
      } else if (code == 'inventory_range_invalid') {
        errors = FieldErrors({
          rangeKey: [result.message],
        });
      } else {
        error = result.message;
      }
    }
    notifySafely();
    return result is WriteDone ? savedId : null;
  }
}
