import '../../../../../../core/services/api_client.dart';
import '../../../../../../core/state/async_view_model.dart';
import '../../../../../../core/state/idempotent_writes.dart';
import '../../common/models/charges_choices.dart';
import '../../regularization/viewmodels/guarded_writes.dart';
import '../models/expense_input.dart';
import '../models/expense_view.dart';
import '../services/expenses_service.dart';

/// Exécute une action sensible : la feuille de réauthentification s'ouvre si
/// le serveur l'exige, puis l'action est rejouée une fois.
typedef ChargesReauth = Future<void> Function(Future<void> Function() action);

class ExpenseViewModel(
  final ExpensesService _service,
  final Future<List<UnitChoice>> Function(String propertyId) _unitsOf,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<ExpenseView>
    with IdempotentWrites<ExpenseView>, GuardedWrites<ExpenseView> {
  @override
  Future<ExpenseView> fetch() async {
    final expense = await _service.show(organization, id);
    return ExpenseView(expense, await _unitsOf(expense.propertyId));
  }

  Future<WriteResult> approve(ChargesReauth reauth) async {
    final result = await guardedWrite(
      'approve|$id',
      (key) =>
          reauth(() => _service.approve(organization, id, idempotencyKey: key)),
    );
    if (result is WriteDone) await load();
    return result;
  }

  Future<WriteResult> cancel(String reason, ChargesReauth reauth) async {
    final result = await guardedWrite(
      'cancel|$id|$reason',
      (key) => reauth(
        () => _service.cancel(organization, id, reason, idempotencyKey: key),
      ),
    );
    if (result is WriteDone) await load();
    return result;
  }

  Future<WriteResult> attach(ExpenseDocument document) async {
    final result = await guardedWrite(
      'file|$id|${Object.hashAll(document.bytes)}',
      (key) =>
          _service.attachFile(organization, id, document, idempotencyKey: key),
    );
    if (result is WriteDone) await load();
    return result;
  }

  Future<DownloadedFile> file(String fileId) =>
      _service.file(organization, id, fileId);
}
