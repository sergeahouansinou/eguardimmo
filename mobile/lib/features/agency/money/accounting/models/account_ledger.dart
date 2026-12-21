import '../../../../../core/models/money.dart';
import '../../../../../core/utils/json_reader.dart';
import 'ledger_refs.dart';

class const LedgerLine({
  required final String id,
  required final String entryId,
  required final String reference,
  required final DateTime date,
  required final String journal,
  required final String label,
  required final Money debit,
  required final Money credit,
  required final Money balance,
  required final MatchRef? match,
}) {
  factory LedgerLine.fromJson(Map<String, Object?> json) => LedgerLine(
    id: Json.string(json, 'id'),
    entryId: Json.string(json, 'entry_id'),
    reference: Json.string(json, 'reference'),
    date: Json.day(json, 'date'),
    journal: Json.string(json, 'journal'),
    label: Json.string(json, 'label'),
    debit: Money.fromJson(json, 'debit'),
    credit: Money.fromJson(json, 'credit'),
    balance: Money.fromJson(json, 'balance'),
    match: MatchRef.read(json, 'match'),
  );
}

class const LedgerGroup({
  required final PartyRef? party,
  required final Money opening,
  required final List<LedgerLine> lines,
  required final Money debit,
  required final Money credit,
  required final Money closing,
}) {
  factory LedgerGroup.fromJson(Map<String, Object?> json) => LedgerGroup(
    party: PartyRef.read(json, 'party'),
    opening: Money.fromJson(json, 'opening_balance'),
    lines: [
      for (final line in Json.list(json['lines'], 'lines'))
        LedgerLine.fromJson(Json.object(line, 'ligne')),
    ],
    debit: Money.fromJson(json, 'debit'),
    credit: Money.fromJson(json, 'credit'),
    closing: Money.fromJson(json, 'closing_balance'),
  );

  String get title => party?.displayName ?? 'Sans tiers';
}

class const AccountLedger({
  required final AccountRef account,
  required final String normalSide,
  required final DateTime from,
  required final DateTime to,
  required final Money opening,
  required final List<LedgerGroup> groups,
  required final Money debit,
  required final Money credit,
  required final Money closing,
}) {
  factory AccountLedger.fromJson(Map<String, Object?> json) {
    final account = Json.child(json, 'account');
    return AccountLedger(
      account: AccountRef.fromJson(account),
      normalSide: Json.string(account, 'normal_side'),
      from: Json.day(json, 'from'),
      to: Json.day(json, 'to'),
      opening: Money.fromJson(json, 'opening_balance'),
      groups: [
        for (final group in Json.list(json['groups'], 'groups'))
          LedgerGroup.fromJson(Json.object(group, 'groupe')),
      ],
      debit: Money.fromJson(json, 'debit'),
      credit: Money.fromJson(json, 'credit'),
      closing: Money.fromJson(json, 'closing_balance'),
    );
  }

  int get lineCount =>
      groups.fold(0, (total, group) => total + group.lines.length);
}
