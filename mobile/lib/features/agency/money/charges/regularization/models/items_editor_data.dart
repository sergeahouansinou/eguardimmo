import '../../common/models/charges_choices.dart';
import '../../common/models/charges_enums.dart';
import 'charge_key.dart';
import 'source_expense.dart';

class const ItemsEditorData({
  required final List<SourceExpense> expenses,
  required final List<ChargeKey> keys,
  required final List<UnitChoice> units,
}) {
  ChargeKey? keyOf(String? id) => keys.where((k) => k.id == id).firstOrNull;

  bool isConsumption(String? keyId) =>
      keyOf(keyId)?.kind == KeyKind.consumption;

  SourceExpense? expense(String id) =>
      expenses.where((e) => e.id == id).firstOrNull;
}
