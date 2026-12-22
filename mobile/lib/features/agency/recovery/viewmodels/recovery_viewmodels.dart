import '../../../../core/state/async_view_model.dart';
import '../models/aged_balance.dart';
import '../models/debt_row.dart';
import '../models/recovery_enums.dart';
import '../services/recovery_service.dart';

class DebtBookViewModel(
  final RecoveryService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<DebtBook> {
  @override
  Future<DebtBook> fetch() => _service.debts(organization, DebtTab.current);
}

class AgedBalanceViewModel(
  final RecoveryService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<AgedBalance> {
  @override
  Future<AgedBalance> fetch() => _service.agedBalance(organization);
}
