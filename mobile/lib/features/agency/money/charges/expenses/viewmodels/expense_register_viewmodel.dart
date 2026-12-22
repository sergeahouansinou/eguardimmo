import '../../../../../../core/state/async_view_model.dart';
import '../../../../../../core/state/idempotent_writes.dart';
import '../../regularization/viewmodels/guarded_writes.dart';
import '../models/expense.dart';
import '../models/expense_filter.dart';
import '../services/expenses_service.dart';
import 'expense_viewmodel.dart';

/// Registre des dépenses, annulées comprises : les filtres partent au
/// serveur, le tri et la recherche restent à l'affichage.
class ExpenseRegisterViewModel(
  final ExpensesService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<List<Expense>>
    with IdempotentWrites<List<Expense>>, GuardedWrites<List<Expense>> {
  ExpenseFilter _filter = ExpenseFilter.none;

  ExpenseFilter get filter => _filter;

  @override
  Future<List<Expense>> fetch() =>
      _service.register(organization, _filter.query);

  Future<void> apply(ExpenseFilter next) {
    _filter = next;
    return load(keepPrevious: false);
  }

  Future<WriteResult> cancel(
    Expense expense,
    String reason,
    ChargesReauth reauth,
  ) async {
    final result = await guardedWrite(
      'cancel|${expense.id}|$reason',
      (key) => reauth(
        () => _service.cancel(
          organization,
          expense.id,
          reason,
          idempotencyKey: key,
        ),
      ),
    );
    if (result is WriteDone) await load();
    return result;
  }
}
