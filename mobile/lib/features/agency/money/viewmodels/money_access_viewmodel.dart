import '../../../../core/state/async_view_model.dart';
import '../models/money_access.dart';
import '../services/money_access_service.dart';

class MoneyAccessViewModel(
  final MoneyAccessService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<MoneyAccess> {
  @override
  Future<MoneyAccess> fetch() => _service.access(organization);
}
