import '../models/bank_reconciliation.dart';
import '../services/reconciliation_service.dart';
import 'banking_viewmodel.dart';

/// Rapprochement mensuel en brouillon le plus récent, `null` s'il n'y en a pas.
class DraftReconciliationViewModel(
  final ReconciliationService _service,
  final String organization, {
  super.logger,
}) extends BankingViewModel<BankReconciliation?> {
  @override
  Future<BankReconciliation?> fetch() async {
    BankReconciliation? latest;
    for (final item in await _service.reconciliations(organization)) {
      if (!item.isDraft) continue;
      if (latest == null || item.asOf.isAfter(latest.asOf)) latest = item;
    }
    return latest;
  }
}
