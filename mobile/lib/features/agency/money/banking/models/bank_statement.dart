import '../../../../../core/models/money.dart';
import '../../../../../core/utils/json_reader.dart';

class const BankStatement({
  required final String id,
  required final String accountId,
  required final String source,
  required final DateTime periodFrom,
  required final DateTime periodTo,
  required final String currency,
  required final int linesTotal,
  required final int linesImported,
  required final int linesDuplicated,
  required final int linesRejected,
  required final bool isCopy,
  required final bool hasFile,
  final String? reference,
  final Money? openingBalance,
  final Money? closingBalance,
  final DateTime? voidedAt,
  final String? voidReason,
  final DateTime? createdAt,
}) {
  factory BankStatement.fromJson(Map<String, Object?> json) => BankStatement(
    id: Json.string(json, 'id'),
    accountId: Json.string(json, 'bank_account_id'),
    source: Json.string(json, 'source'),
    reference: Json.stringOrNull(json, 'statement_ref'),
    periodFrom: Json.day(json, 'period_from'),
    periodTo: Json.day(json, 'period_to'),
    openingBalance: Money.fromJsonOrNull(json, 'opening_balance'),
    closingBalance: Money.fromJsonOrNull(json, 'closing_balance'),
    currency: Json.string(json, 'currency'),
    linesTotal: Json.integer(json, 'lines_total'),
    linesImported: Json.integer(json, 'lines_imported'),
    linesDuplicated: Json.integer(json, 'lines_duplicated'),
    linesRejected: Json.integer(json, 'lines_rejected'),
    isCopy: Json.boolean(json, 'is_copy'),
    hasFile: Json.boolean(json, 'has_file'),
    voidedAt: Json.dateOrNull(json, 'voided_at'),
    voidReason: Json.stringOrNull(json, 'void_reason'),
    createdAt: Json.dateOrNull(json, 'created_at'),
  );

  bool get isVoid => voidedAt != null;

  String get sourceLabel => switch (source) {
    'camt053' => 'camt.053',
    'mt940' => 'MT940',
    'cfonb120' => 'CFONB 120',
    'csv' => 'CSV',
    'aggregator' => 'Agrégateur',
    _ => source,
  };
}

class const PreviewLine({
  required final int number,
  required final DateTime bookingDate,
  required final String direction,
  required final Money amount,
  required final String label,
}) {
  factory PreviewLine.fromJson(Map<String, Object?> json) => PreviewLine(
    number: Json.integer(json, 'number'),
    bookingDate: Json.day(json, 'booking_date'),
    direction: Json.string(json, 'direction'),
    amount: Money.fromJson(json, 'amount'),
    label: Json.string(json, 'label'),
  );
}

class const RejectedLine({
  required final int line,
  required final String code,
}) {
  factory RejectedLine.fromJson(Map<String, Object?> json) => RejectedLine(
    line: Json.integer(json, 'line'),
    code: Json.string(json, 'code'),
  );

  static List<RejectedLine> list(Object? value) => [
    for (final entry in Json.list(value, 'rejected'))
      RejectedLine.fromJson(Json.object(entry, 'ligne rejetée')),
  ];
}

class const StatementPreview({
  required final DateTime periodFrom,
  required final DateTime periodTo,
  required final String currency,
  required final int linesTotal,
  required final int wouldImport,
  required final int wouldDuplicate,
  required final int alreadyImported,
  required final List<RejectedLine> rejected,
  required final bool isCopy,
  required final List<PreviewLine> lines,
  final String? reference,
}) {
  factory StatementPreview.fromJson(Map<String, Object?> json) =>
      StatementPreview(
        reference: Json.stringOrNull(json, 'statement_ref'),
        periodFrom: Json.day(json, 'period_from'),
        periodTo: Json.day(json, 'period_to'),
        currency: Json.string(json, 'currency'),
        linesTotal: Json.integer(json, 'lines_total'),
        wouldImport: Json.integer(json, 'would_import'),
        wouldDuplicate: Json.integer(json, 'would_duplicate'),
        alreadyImported: Json.integer(json, 'already_imported'),
        rejected: RejectedLine.list(json['rejected']),
        isCopy: Json.boolean(json, 'is_copy'),
        lines: [
          for (final line in Json.list(json['lines'], 'lines'))
            PreviewLine.fromJson(Json.object(line, 'ligne')),
        ],
      );
}

class const StatementImport({
  required final BankStatement statement,
  required final List<RejectedLine> rejected,
}) {}
