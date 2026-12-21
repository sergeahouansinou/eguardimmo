import '../../../../../core/models/money.dart';
import '../../../../../core/utils/json_reader.dart';
import 'ledger_refs.dart';

class const JournalLine({
  required final String id,
  required final String entryId,
  required final String reference,
  required final int position,
  required final DateTime date,
  required final String journal,
  required final String label,
  required final AccountRef account,
  required final PartyRef? party,
  required final String? leaseId,
  required final Money debit,
  required final Money credit,
  required final Money? balance,
  required final MatchRef? match,
  required final bool isReversal,
}) {
  factory JournalLine.fromJson(Map<String, Object?> json) => JournalLine(
    id: Json.string(json, 'id'),
    entryId: Json.string(json, 'entry_id'),
    reference: Json.string(json, 'reference'),
    position: Json.integer(json, 'position'),
    date: Json.day(json, 'date'),
    journal: Json.string(json, 'journal'),
    label: Json.string(json, 'label'),
    account: AccountRef.fromJson(Json.child(json, 'account')),
    party: PartyRef.read(json, 'party'),
    leaseId: Json.stringOrNull(json, 'lease_id'),
    debit: Money.fromJson(json, 'debit'),
    credit: Money.fromJson(json, 'credit'),
    balance: Money.fromJsonOrNull(json, 'balance'),
    match: MatchRef.read(json, 'match'),
    isReversal: Json.boolean(json, 'is_reversal'),
  );

  bool get isDebit => !debit.isZero;

  Money get amount => isDebit ? debit : credit;
}

class const LineTotals({
  required final int page,
  required final int perPage,
  required final int total,
  required final Money debit,
  required final Money credit,
}) {
  factory LineTotals.fromJson(Map<String, Object?> meta) => LineTotals(
    page: Json.integer(meta, 'page'),
    perPage: Json.integer(meta, 'per_page'),
    total: Json.integer(meta, 'total'),
    debit: Money.fromJson(meta, 'debit'),
    credit: Money.fromJson(meta, 'credit'),
  );

  bool hasMoreAfter(int loaded) => loaded < total;
}

class const LinePage({
  required final List<JournalLine> lines,
  required final LineTotals totals,
}) {
  factory LinePage.fromBody(Object? body, String where) {
    final root = Json.object(body, where);
    final data = Json.child(root, 'data');
    return LinePage(
      lines: [
        for (final line in Json.list(data['lines'], '$where.lines'))
          JournalLine.fromJson(Json.object(line, 'ligne')),
      ],
      totals: LineTotals.fromJson(Json.child(root, 'meta')),
    );
  }
}
