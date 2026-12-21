import '../../../../../core/models/money.dart';
import '../../../../../core/utils/json_reader.dart';

class const LedgerSummary({
  required final DateTime asOf,
  required final Money tenantDebts,
  required final int debtorAccounts,
  required final Money ownerPayable,
  required final Money trustBank,
  required final Money bank,
  required final int unmatchedCount,
  required final DateTime? unmatchedSince,
}) {
  factory LedgerSummary.fromJson(Map<String, Object?> json) {
    final debts = Json.child(json, 'tenant_debts');
    final unmatched = Json.child(json, 'unmatched');
    return LedgerSummary(
      asOf: Json.day(json, 'as_of'),
      tenantDebts: Money.fromJson(debts, 'amount'),
      debtorAccounts: Json.integer(debts, 'debtor_accounts'),
      ownerPayable: Money.fromJson(json, 'owner_payable'),
      trustBank: Money.fromJson(json, 'trust_bank'),
      bank: Money.fromJson(json, 'bank'),
      unmatchedCount: Json.integer(unmatched, 'count'),
      unmatchedSince: unmatched['since'] == null
          ? null
          : Json.day(unmatched, 'since'),
    );
  }
}
