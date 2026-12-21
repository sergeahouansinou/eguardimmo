import '../money_route_names.dart';
import 'models/bank_account.dart';
import 'viewmodels/accounts_viewmodels.dart';

abstract final class BankingRoutes() {
  static const account = '${MoneyRoutes.bankAccounts}/detail';
  static const accountForm = '${MoneyRoutes.bankAccounts}/formulaire';
  static const statements = '${MoneyRoutes.bankAccounts}/releves';
  static const statement = '${MoneyRoutes.bankAccounts}/releves/detail';
  static const statementImport = '${MoneyRoutes.bankAccounts}/releves/import';

  static const line = '${MoneyRoutes.bankLines}/detail';
  static const bookLines = '${MoneyRoutes.bankLines}/ecritures';
  static const rules = '${MoneyRoutes.bankLines}/regles';
  static const rule = '${MoneyRoutes.bankLines}/regles/formulaire';

  static const reconciliation = '${MoneyRoutes.reconciliations}/detail';
  static const reconciliationBuild = '${MoneyRoutes.reconciliations}/nouveau';

  static const onlinePayment = '${MoneyRoutes.onlinePayments}/detail';
}

/// Argument de la route du formulaire d'un compte : création, modification
/// ou remplacement d'un compte existant.
class const AccountFormArgs(
  final AccountFormMode mode, {
  final BankAccount? account,
}) {}
