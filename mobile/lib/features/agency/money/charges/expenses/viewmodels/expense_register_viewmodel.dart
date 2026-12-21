import '../../../../../../core/state/async_view_model.dart';
import '../models/expense.dart';
import '../models/expense_queries.dart';
import '../services/expenses_service.dart';

/// Registre complet des dépenses, annulées comprises : les filtres partent
/// au serveur, le tri et la recherche restent à l'affichage.
class ExpenseRegisterViewModel(
  final ExpensesService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<List<Expense>> {
  RegisterQuery _query = const RegisterQuery();

  RegisterQuery get query => _query;

  @override
  Future<List<Expense>> fetch() => _service.register(organization, _query);

  Future<void> apply(RegisterQuery next) {
    _query = next;
    return load(keepPrevious: false);
  }
}
