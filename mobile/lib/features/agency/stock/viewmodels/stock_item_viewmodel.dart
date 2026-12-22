import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/stock_item.dart';
import '../models/stock_movement.dart';
import '../services/stock_service.dart';

class const ItemDetail({
  required final StockItem item,
  required final List<StockMovement> movements,
}) {}

class StockItemViewModel(
  final StockService _service,
  final String organization,
  final String itemId, {
  super.logger,
}) extends AsyncViewModel<ItemDetail> with IdempotentWrites<ItemDetail> {
  @override
  Future<ItemDetail> fetch() async {
    final item = await _service.item(organization, itemId);
    final movements = await _service.itemMovements(organization, itemId);
    return ItemDetail(item: item, movements: movements.items);
  }

  Future<WriteResult> toggleActive() async {
    final current = state.dataOrNull?.item;
    if (current == null) return const WriteIgnored();
    final target = !current.active;
    final result = await write(
      'active:$target',
      (_) => _service.setActive(organization, itemId, active: target),
    );
    if (result is WriteDone) await load();
    return result;
  }
}
