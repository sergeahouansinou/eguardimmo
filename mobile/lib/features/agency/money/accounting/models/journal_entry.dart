import '../../../../../core/models/money.dart';
import '../../../../../core/utils/json_reader.dart';
import 'ledger_refs.dart';

class const EntryLine({
  required final String id,
  required final int position,
  required final AccountRef account,
  required final Money debit,
  required final Money credit,
  required final String? leaseId,
  required final String? partyId,
  required final String? itemType,
}) {
  factory EntryLine.fromJson(Map<String, Object?> json) => EntryLine(
    id: Json.string(json, 'id'),
    position: Json.integer(json, 'position'),
    account: AccountRef.fromJson(Json.child(json, 'account')),
    debit: Money.fromJson(json, 'debit'),
    credit: Money.fromJson(json, 'credit'),
    leaseId: Json.stringOrNull(json, 'lease_id'),
    partyId: Json.stringOrNull(json, 'party_id'),
    itemType: Json.childOrNull(json, 'item') == null
        ? null
        : Json.string(Json.child(json, 'item'), 'type'),
  );

  bool get isDebit => !debit.isZero;

  Money get amount => isDebit ? debit : credit;
}

class const JournalEntry({
  required final String id,
  required final String reference,
  required final int fiscalYear,
  required final int number,
  required final String journal,
  required final DateTime entryDate,
  required final String label,
  required final String sourceType,
  required final String? reversalOfId,
  required final DateTime postedAt,
  required final int? linesCount,
  required final List<EntryLine> lines,
}) {
  factory JournalEntry.fromJson(Map<String, Object?> json) => JournalEntry(
    id: Json.string(json, 'id'),
    reference: Json.string(json, 'reference'),
    fiscalYear: Json.integer(json, 'fiscal_year'),
    number: Json.integer(json, 'number'),
    journal: Json.string(json, 'journal'),
    entryDate: Json.day(json, 'entry_date'),
    label: Json.string(json, 'label'),
    sourceType: Json.string(Json.child(json, 'source'), 'type'),
    reversalOfId: Json.stringOrNull(json, 'reversal_of_id'),
    postedAt: Json.date(json, 'posted_at'),
    linesCount: Json.integerOrNull(json, 'lines_count'),
    lines: [
      for (final line in Json.list(json['lines'] ?? const <Object?>[], 'lines'))
        EntryLine.fromJson(Json.object(line, 'ligne')),
    ],
  );

  bool get isReversal => reversalOfId != null;
}
