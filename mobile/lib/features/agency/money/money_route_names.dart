import '../../../core/routes/app_routes.dart';

/// Écrans d'entrée du menu Argent : chaque sous-domaine les implémente et
/// ajoute ses propres routes de détail sous son préfixe.
abstract final class MoneyRoutes() {
  static const _home = RouteName.agencyMoneyHome;

  static const rentOverview = '$_home/loyers';
  static const installments = '$_home/echeances';
  static const payments = '$_home/encaissements';
  static const receipts = '$_home/quittances';

  static const invoices = '$_home/factures';
  static const creditNotes = '$_home/avoirs';

  static const expenses = '$_home/depenses';
  static const exercises = '$_home/regularisations';

  static const bankAccounts = '$_home/banque';
  static const bankLines = '$_home/banque/transactions';
  static const reconciliations = '$_home/banque/rapprochements';
  static const onlinePayments = '$_home/paiements-en-ligne';
  static const paymentAccount = '$_home/paiements-en-ligne/compte';

  static const payouts = '$_home/reversements';
  static const holds = '$_home/retenues';
  static const fees = '$_home/honoraires';
  static const trust = '$_home/fonds-de-tiers';
  static const payoutRequests = '$_home/comptes-de-reversement';

  static const ledger = '$_home/grand-livre';
  static const entries = '$_home/ecritures';
  static const trialBalance = '$_home/balance';
  static const periods = '$_home/periodes';
}
