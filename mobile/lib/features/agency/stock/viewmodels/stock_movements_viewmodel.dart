import '../models/movement_kind.dart';
import '../models/stock_movement.dart';
import '../models/stock_page.dart';
import '../services/stock_service.dart';
import 'paged_stock_viewmodel.dart';

class StockMovementsViewModel(
  final StockService _service,
  final String organization, {
  super.logger,
}) extends PagedStockViewModel<StockMovement> {
  MovementKind? _kind;

  MovementKind? get kind => _kind;

  @override
  Future<StockPage<StockMovement>> fetchPage(int page) =>
      _service.movements(organization, kind: _kind, page: page);

  Future<void> filterBy(MovementKind? kind) {
    _kind = kind;
    return load(keepPrevious: false);
  }
}
