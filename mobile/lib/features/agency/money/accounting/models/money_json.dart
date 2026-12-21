import '../../../../../core/models/money.dart';
import '../../../../../core/utils/json_reader.dart';

/// Montant d'une liste de l'API (`[{amount, currency}]`), sans clé parente.
Money moneyOf(Object? entry, String where) {
  final json = Json.object(entry, where);
  return Money(Json.integer(json, 'amount'), Json.string(json, 'currency'));
}
