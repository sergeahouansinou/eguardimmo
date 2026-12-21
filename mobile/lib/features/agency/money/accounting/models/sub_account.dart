import '../../../../../core/models/money.dart';
import '../../../../../core/utils/json_reader.dart';
import 'ledger_refs.dart';

class const PartyBalance({
  required final PartyRef party,
  required final Money balance,
  required final int lines,
}) {
  factory PartyBalance.fromJson(Map<String, Object?> json) => PartyBalance(
    party: PartyRef.fromJson(Json.child(json, 'party')),
    balance: Money.fromJson(json, 'balance'),
    lines: Json.integer(json, 'lines'),
  );
}

class const PartyBalancePage({
  required final List<PartyBalance> items,
  required final int page,
  required final int total,
}) {
  factory PartyBalancePage.fromBody(Object? body) {
    final root = Json.object(body, 'tiers du compte');
    final meta = Json.child(root, 'meta');
    return PartyBalancePage(
      items: [
        for (final entry in Json.dataList(root, 'tiers du compte'))
          PartyBalance.fromJson(Json.object(entry, 'tiers')),
      ],
      page: Json.integer(meta, 'page'),
      total: Json.integer(meta, 'total'),
    );
  }

  bool get hasMore => items.length < total;
}
