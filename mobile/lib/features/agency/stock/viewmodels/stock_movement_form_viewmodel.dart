import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../forms/field_errors.dart';
import '../models/stock_drafts.dart';
import '../models/stock_item.dart';
import '../services/stock_service.dart';

class StockMovementFormViewModel(
  final StockService _service,
  final String organization, {
  final String? itemId,
  super.logger,
}) extends AsyncViewModel<StockItem?> with IdempotentWrites<StockItem?> {
  static const _quantityCodes = {
    'insufficient_stock',
    'inventory_quantity_too_large',
  };

  FieldErrors errors = FieldErrors.none;
  String? error;

  @override
  Future<StockItem?> fetch() async {
    final id = itemId;
    return id == null ? null : _service.item(organization, id);
  }

  Future<bool> submit(MovementDraft draft) async {
    errors = FieldErrors.none;
    error = null;
    String? code;
    final result = await write(draft.toBody().toString(), (key) async {
      try {
        await _service.recordMovement(organization, draft, idempotencyKey: key);
      } on ApiException catch (failure) {
        code = failure.code;
        rethrow;
      }
    });
    if (result is WriteRefused) {
      if (result.fieldErrors.isNotEmpty) {
        errors = FieldErrors(result.fieldErrors);
      } else if (_quantityCodes.contains(code)) {
        errors = FieldErrors({
          'quantity': [result.message],
        });
      } else {
        error = result.message;
      }
    }
    notifySafely();
    return result is WriteDone;
  }
}
