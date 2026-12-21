import '../../../../../core/models/money.dart';
import '../../../../../core/utils/json_reader.dart';
import 'journal_line.dart';

class const LeaseSummary({
  required final DateTime asOf,
  required final Money balance,
  required final Money called,
  required final Money paid,
  required final Money depositHeld,
  required final DateTime? lastPaymentOn,
}) {
  factory LeaseSummary.fromJson(Map<String, Object?> json) => LeaseSummary(
    asOf: Json.day(json, 'as_of'),
    balance: Money.fromJson(json, 'balance'),
    called: Money.fromJson(json, 'called'),
    paid: Money.fromJson(json, 'paid'),
    depositHeld: Money.fromJson(json, 'deposit_held'),
    lastPaymentOn: json['last_payment_on'] == null
        ? null
        : Json.day(json, 'last_payment_on'),
  );
}

class const LeaseMovements({
  required final Money opening,
  required final Money debit,
  required final Money credit,
  required final Money closing,
  required final LeaseSummary summary,
  required final List<JournalLine> lines,
  required final LineTotals totals,
}) {
  factory LeaseMovements.fromBody(Object? body) {
    final root = Json.object(body, 'situation du bail');
    final data = Json.child(root, 'data');
    return LeaseMovements(
      opening: Money.fromJson(data, 'opening_balance'),
      debit: Money.fromJson(data, 'debit'),
      credit: Money.fromJson(data, 'credit'),
      closing: Money.fromJson(data, 'closing_balance'),
      summary: LeaseSummary.fromJson(Json.child(data, 'summary')),
      lines: [
        for (final line in Json.list(data['lines'], 'lines'))
          JournalLine.fromJson(Json.object(line, 'ligne')),
      ],
      totals: LineTotals.fromJson(Json.child(root, 'meta')),
    );
  }

  LeaseMovements append(LeaseMovements next) => LeaseMovements(
    opening: opening,
    debit: debit,
    credit: credit,
    closing: closing,
    summary: summary,
    lines: [...lines, ...next.lines],
    totals: next.totals,
  );
}
