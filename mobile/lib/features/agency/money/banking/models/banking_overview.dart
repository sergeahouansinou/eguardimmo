import '../../../../../core/models/money.dart';
import '../../../../../core/utils/json_reader.dart';
import 'bank_enums.dart';

class const OverviewAccount({
  required final String id,
  required final String label,
  required final String last4,
  required final LedgerRole ledgerRole,
  required final String currency,
  final String? bankName,
}) {
  factory OverviewAccount.fromJson(Map<String, Object?> json) =>
      OverviewAccount(
        id: Json.string(json, 'id'),
        label: Json.string(json, 'label'),
        bankName: Json.stringOrNull(json, 'bank_name'),
        last4: Json.string(json, 'last4'),
        ledgerRole: LedgerRole.parse(Json.string(json, 'ledger_role')),
        currency: Json.string(json, 'currency'),
      );
}

class const BankingCounts({
  required final int unmatched,
  required final int suggested,
  final int matched = 0,
  final int ignored = 0,
  final int reconciliations = 0,
}) {
  factory BankingCounts.fromJson(Map<String, Object?> json) => BankingCounts(
    unmatched: Json.integer(json, 'unmatched'),
    suggested: Json.integer(json, 'suggested'),
  );
}

class const LastStatement({
  required final String id,
  required final DateTime periodFrom,
  required final DateTime periodTo,
  required final String source,
}) {
  factory LastStatement.fromJson(Map<String, Object?> json) => LastStatement(
    id: Json.string(json, 'id'),
    periodFrom: Json.day(json, 'period_from'),
    periodTo: Json.day(json, 'period_to'),
    source: Json.string(json, 'source'),
  );
}

class const BankingOverview({
  required final BankingCounts counts,
  final OverviewAccount? account,
  final DateTime? balanceAsOf,
  final Money? bankBalance,
  final String? bankBalanceSource,
  final Money? bookBalance,
  final Money? gap,
  final LastStatement? lastStatement,
  final DateTime? lastReconciledOn,
}) {
  factory BankingOverview.fromJson(Map<String, Object?> json) {
    final counts = Json.child(json, 'counts');
    final account = Json.childOrNull(json, 'account');
    final statement = Json.childOrNull(json, 'last_statement');
    return BankingOverview(
      account: account == null ? null : OverviewAccount.fromJson(account),
      balanceAsOf: json['balance_as_of'] == null
          ? null
          : Json.day(json, 'balance_as_of'),
      bankBalance: Money.fromJsonOrNull(json, 'bank_balance'),
      bankBalanceSource: Json.stringOrNull(json, 'bank_balance_source'),
      bookBalance: Money.fromJsonOrNull(json, 'book_balance'),
      gap: Money.fromJsonOrNull(json, 'gap'),
      counts: BankingCounts(
        unmatched: Json.integer(counts, 'unmatched'),
        suggested: Json.integer(counts, 'suggested'),
        matched: Json.integer(counts, 'matched'),
        ignored: Json.integer(counts, 'ignored'),
        reconciliations: Json.integer(counts, 'reconciliations'),
      ),
      lastStatement: statement == null
          ? null
          : LastStatement.fromJson(statement),
      lastReconciledOn: json['last_reconciled_on'] == null
          ? null
          : Json.day(json, 'last_reconciled_on'),
    );
  }
}
