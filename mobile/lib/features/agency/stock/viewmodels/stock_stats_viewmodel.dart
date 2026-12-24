import '../../../../core/state/async_view_model.dart';
import '../models/stock_stats.dart';
import '../services/stock_service.dart';

class StockStatsViewModel(
  final StockService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<StockStats> {
  @override
  Future<StockStats> fetch() => _service.stats(organization);
}
