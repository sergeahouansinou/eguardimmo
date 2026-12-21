import '../../common/models/charges_choices.dart';
import 'expense.dart';

/// Fiche d'une dépense avec la référence de son lot, nommée par le serveur.
class const ExpenseView(final Expense expense, final List<UnitChoice> units) {
  ExpenseView withExpense(Expense value) => ExpenseView(value, units);

  String? get unitReference =>
      units.where((u) => u.id == expense.unitId).firstOrNull?.reference;
}
