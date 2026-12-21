import '../../../../../core/models/money.dart';
import '../../../../../core/utils/json_reader.dart';
import 'money_json.dart';

/// Mouvements d'un compte sur la période demandée, dans le sens normal du
/// compte ; la devise est celle de [closing].
class const AccountMovement({
  required final Money opening,
  required final Money debit,
  required final Money credit,
  required final Money closing,
}) {
  factory AccountMovement.fromJson(Map<String, Object?> json) =>
      AccountMovement(
        opening: Money.fromJson(json, 'opening_balance'),
        debit: Money.fromJson(json, 'debit'),
        credit: Money.fromJson(json, 'credit'),
        closing: Money.fromJson(json, 'closing_balance'),
      );

  String get currency => closing.currency;
}

class const LedgerAccount({
  required final String id,
  required final String code,
  required final String label,
  required final String role,
  required final String normalSide,
  required final List<Money> balances,
  required final List<AccountMovement> movements,
}) {
  factory LedgerAccount.fromJson(Map<String, Object?> json) => LedgerAccount(
    id: Json.string(json, 'id'),
    code: Json.string(json, 'code'),
    label: Json.string(json, 'label'),
    role: Json.string(json, 'role'),
    normalSide: Json.string(json, 'normal_side'),
    balances: [
      for (final entry in Json.list(json['balances'], 'balances'))
        moneyOf(entry, 'solde'),
    ],
    movements: [
      for (final entry in Json.list(
        json['movements'] ?? const <Object?>[],
        'movements',
      ))
        AccountMovement.fromJson(Json.object(entry, 'mouvement')),
    ],
  );

  String get title => '$code · $label';

  Set<String> get currencies => {
    for (final balance in balances) balance.currency,
    for (final movement in movements) movement.currency,
  };

  Money? balanceIn(String currency) {
    for (final balance in balances) {
      if (balance.currency == currency) return balance;
    }
    return null;
  }

  AccountMovement? movementIn(String currency) {
    for (final movement in movements) {
      if (movement.currency == currency) return movement;
    }
    return null;
  }
}
