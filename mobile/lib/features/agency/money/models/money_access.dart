import '../../../../core/utils/json_reader.dart';

enum MoneyLevel(final String key) {
  none('none'),
  read('read'),
  prepare('prepare'),
  write('write'),
  writeTwoFactor('write_two_factor');

  static MoneyLevel parse(String key) =>
      values.firstWhere((level) => level.key == key, orElse: () => none);

  bool get canRead => this != none;

  bool get canWrite => this == write || this == writeTwoFactor;
}

/// Droits financiers du rôle courant, lus dans `GET /org/{organisation}/roles`.
/// Indication d'affichage seulement : le serveur applique les droits.
class const MoneyAccess(final Map<String, MoneyLevel> levels) {
  factory MoneyAccess.fromJson(Map<String, Object?> json) {
    final role = Json.string(json, 'current_role');
    final levels = <String, MoneyLevel>{};
    for (final entry in Json.list(json['domains'], 'domains')) {
      final domain = Json.object(entry, 'domaine');
      final byRole = Json.child(domain, 'levels');
      levels[Json.string(domain, 'key')] = MoneyLevel.parse(
        Json.string(byRole, role),
      );
    }
    return MoneyAccess(levels);
  }

  MoneyLevel level(String domain) => levels[domain] ?? MoneyLevel.none;

  bool canRead(String domain) => level(domain).canRead;

  bool canWrite(String domain) => level(domain).canWrite;
}

abstract final class MoneyDomain() {
  static const rentCollection = 'rent_collection';
  static const rentOperations = 'rent_operations';
  static const rentRefunds = 'rent_refunds';
  static const invoices = 'invoices';
  static const creditNotes = 'credit_notes';
  static const ownerFunds = 'owner_funds';
  static const ownerFundsSensitive = 'owner_funds_sensitive';
  static const charges = 'charges';
  static const chargesThirdParty = 'charges_third_party';
  static const chargesIssue = 'charges_issue';
  static const banking = 'banking';
  static const bankingAccounts = 'banking_accounts';
  static const accountingLedger = 'accounting_ledger';
  static const accountingMatching = 'accounting_matching';
  static const accountingPeriods = 'accounting_periods';
  static const onlinePayments = 'online_payments';
  static const pspAccount = 'psp_account';
}
