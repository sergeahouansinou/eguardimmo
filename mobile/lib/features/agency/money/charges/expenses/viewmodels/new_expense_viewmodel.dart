import '../../../../../../core/state/async_view_model.dart';
import '../../../../../../core/state/idempotent_writes.dart';
import '../../common/models/charges_enums.dart';
import '../../regularization/viewmodels/guarded_writes.dart';
import '../models/expense.dart';
import '../models/expense_input.dart';
import '../models/expense_queries.dart';
import '../services/expenses_service.dart';
import 'expense_viewmodel.dart';

/// Saisie d'une dépense : une seule demande à la fois, la même clé tant que
/// la saisie ne change pas.
class NewExpenseViewModel(
  final ExpensesService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<void>
    with IdempotentWrites<void>, GuardedWrites<void> {
  String? _createdId;
  bool _pendingApproval = false;

  String? get createdId => _createdId;
  bool get pendingApproval => _pendingApproval;

  @override
  Future<void> fetch() async {}

  /// Dernière dépense non annulée du registre : de quoi reprendre le bien,
  /// la catégorie et le bénéficiaire. Null quand le registre n'en a pas.
  Future<Expense?> latest() async {
    final all = await _service.register(organization, const RegisterQuery());
    final open = [
      for (final expense in all)
        if (expense.status != ExpenseStatus.cancelled) expense,
    ]..sort((a, b) => b.documentOn.compareTo(a.documentOn));
    return open.firstOrNull;
  }

  Future<WriteResult> record(ExpenseInput input, ChargesReauth reauth) =>
      guardedWrite(input.fingerprint, (key) async {
        await reauth(() async {
          final expense = await _service.record(
            organization,
            input,
            idempotencyKey: key,
          );
          _createdId = expense.id;
          _pendingApproval = expense.awaitsApproval;
        });
      });
}
