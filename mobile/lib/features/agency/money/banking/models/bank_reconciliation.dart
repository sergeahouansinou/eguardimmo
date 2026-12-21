import '../../../../../core/models/money.dart';
import '../../../../../core/utils/json_reader.dart';
import 'bank_enums.dart';

class const ReconciliationItem({
  required final String id,
  required final String direction,
  required final int amount,
}) {
  factory ReconciliationItem.fromJson(Map<String, Object?> json) =>
      ReconciliationItem(
        id: Json.string(json, 'id'),
        direction:
            Json.stringOrNull(json, 'direction') ??
            Json.stringOrNull(json, 'side') ??
            '',
        amount: Json.integer(json, 'amount'),
      );
}

class const ReconciliationGap({
  required final int expectedOpening,
  required final int actualOpening,
}) {
  factory ReconciliationGap.fromJson(Map<String, Object?> json) =>
      ReconciliationGap(
        expectedOpening: Json.integer(json, 'expected_opening'),
        actualOpening: Json.integer(json, 'actual_opening'),
      );
}

class const BankReconciliation({
  required final String id,
  required final String accountId,
  required final DateTime asOf,
  required final String currency,
  required final ReconciliationStatus status,
  required final String bankBalanceSource,
  required final Money bankBalance,
  required final bool hasBalanceProof,
  required final Money bookBalance,
  required final Money unmatchedLinesTotal,
  required final Money unmatchedEntriesTotal,
  required final Money ignoredTotal,
  required final Money timingDifference,
  required final Money unexplainedDifference,
  required final bool hasGap,
  required final bool validatable,
  required final List<ReconciliationItem> unmatchedLines,
  required final List<ReconciliationItem> ignoredLines,
  required final List<ReconciliationItem> unmatchedEntries,
  required final List<ReconciliationGap> gaps,
  required final bool truncated,
  final DateTime? validatedAt,
}) {
  factory BankReconciliation.fromJson(Map<String, Object?> json) {
    final items = Json.child(json, 'items');
    List<ReconciliationItem> read(String key) => [
      for (final entry in Json.list(items[key] ?? const <Object?>[], key))
        ReconciliationItem.fromJson(Json.object(entry, key)),
    ];
    return BankReconciliation(
      id: Json.string(json, 'id'),
      accountId: Json.string(json, 'bank_account_id'),
      asOf: Json.day(json, 'as_of'),
      currency: Json.string(json, 'currency'),
      status: ReconciliationStatus.parse(Json.string(json, 'status')),
      bankBalanceSource: Json.string(json, 'bank_balance_source'),
      bankBalance: Money.fromJson(json, 'bank_balance'),
      hasBalanceProof: Json.boolean(json, 'has_balance_proof'),
      bookBalance: Money.fromJson(json, 'book_balance'),
      unmatchedLinesTotal: Money.fromJson(json, 'unmatched_lines_total'),
      unmatchedEntriesTotal: Money.fromJson(json, 'unmatched_entries_total'),
      ignoredTotal: Money.fromJson(json, 'ignored_total'),
      timingDifference: Money.fromJson(json, 'timing_difference'),
      unexplainedDifference: Money.fromJson(json, 'unexplained_difference'),
      hasGap: Json.boolean(json, 'has_gap'),
      validatable: Json.boolean(json, 'validatable'),
      unmatchedLines: read('unmatched_lines'),
      ignoredLines: read('ignored_lines'),
      unmatchedEntries: read('unmatched_entries'),
      gaps: [
        for (final gap in Json.list(items['gaps'] ?? const <Object?>[], 'gaps'))
          ReconciliationGap.fromJson(Json.object(gap, 'trou')),
      ],
      truncated: items['truncated'] == true,
      validatedAt: Json.dateOrNull(json, 'validated_at'),
    );
  }

  bool get isDraft => status == ReconciliationStatus.draft;

  String get sourceLabel => switch (bankBalanceSource) {
    'statement' => 'Solde du relevé',
    'manual' => 'Solde saisi',
    'computed' => 'Solde calculé',
    _ => bankBalanceSource,
  };
}
