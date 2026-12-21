import '../../../../core/models/money.dart';
import '../../../../core/utils/json_reader.dart';

class const StatementLine({
  required final DateTime date,
  required final String label,
  required final String reference,
  required final bool isReversal,
  required final Money debit,
  required final Money credit,
  required final Money balance,
}) {
  factory StatementLine.fromJson(Map<String, Object?> json) => StatementLine(
    date: Json.day(json, 'date'),
    label: Json.string(json, 'label'),
    reference: Json.string(json, 'reference'),
    isReversal: Json.boolean(json, 'is_reversal'),
    debit: Money.fromJson(json, 'debit'),
    credit: Money.fromJson(json, 'credit'),
    balance: Money.fromJson(json, 'balance'),
  );
}

/// Relevé du compte du mandant sur une période : soldes et lignes du serveur.
class const MandantStatement({
  required final DateTime from,
  required final DateTime to,
  required final Money opening,
  required final Money closing,
  required final List<StatementLine> lines,
}) {
  factory MandantStatement.fromJson(Map<String, Object?> json) =>
      MandantStatement(
        from: Json.day(json, 'from'),
        to: Json.day(json, 'to'),
        opening: Money.fromJson(json, 'opening_balance'),
        closing: Money.fromJson(json, 'closing_balance'),
        lines: [
          for (final line in Json.list(json['lines'], 'lignes'))
            StatementLine.fromJson(Json.object(line, 'ligne')),
        ],
      );
}
