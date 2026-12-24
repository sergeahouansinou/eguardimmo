import '../../../core/models/money.dart';
import '../../../core/utils/json_reader.dart';
import 'payout_account.dart';

enum PayoutPhase(final String label) {
  pending('En cours'),
  paid('Versé'),
  returned('Retourné');

  static PayoutPhase parse(String value) => switch (value) {
    'pending' => pending,
    'paid' => paid,
    'returned' => returned,
    _ => throw FormatException('Statut de virement inconnu : $value'),
  };
}

class const PayoutEntry({
  required final String id,
  required final String number,
  required final PayoutPhase phase,
  required final Money amount,
  final DateTime? date,
  final String? bankLast4,
  final String? agencyName,
  final String? mandantName,
}) {
  factory PayoutEntry.fromJson(Map<String, Object?> json) => PayoutEntry(
    id: Json.string(json, 'id'),
    number: Json.string(json, 'number'),
    phase: PayoutPhase.parse(Json.string(json, 'status')),
    amount: Money.fromJson(json, 'amount'),
    date: json['date'] == null ? null : Json.day(json, 'date'),
    bankLast4: Json.stringOrNull(json, 'bank_last4'),
    agencyName: Json.stringOrNull(Json.child(json, 'agency'), 'name'),
    mandantName: Json.stringOrNull(Json.child(json, 'mandant'), 'name'),
  );
}

class const NextPayout({
  final DateTime? date,
  final String? notice,
  final Money? net,
  final Money? fees,
}) {
  bool get isEmpty => date == null && notice == null && net == null;
}

class const PayoutsBoard({
  required final List<PayoutEntry> entries,
  required final NextPayout next,
  required final PayoutAccount? account,
}) {}
