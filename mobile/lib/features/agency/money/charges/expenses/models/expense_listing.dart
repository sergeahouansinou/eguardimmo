import '../../../../../../core/models/money.dart';
import '../../common/models/charges_choices.dart';
import '../../common/models/charges_enums.dart';
import 'expense.dart';
import 'expense_filter.dart';

/// Dépenses affichées après recherche et tri, avec le total des dépenses non
/// annulées : une somme d'entiers du serveur, jamais recalculée autrement.
class const ExpenseListing(final List<Expense> items, final Money? total) {
  factory ExpenseListing.build(
    List<Expense> all,
    ChargesChoices? choices, {
    String search = '',
    ExpenseSort sort = ExpenseSort.recent,
  }) {
    final needle = search.trim().toLowerCase();
    final indexed = [
      for (var i = 0; i < all.length; i++)
        if (needle.isEmpty || _haystack(all[i], choices).contains(needle))
          (index: i, expense: all[i]),
    ];
    indexed.sort((a, b) {
      final order = switch (sort) {
        ExpenseSort.recent => b.expense.documentOn.compareTo(
          a.expense.documentOn,
        ),
        ExpenseSort.oldest => a.expense.documentOn.compareTo(
          b.expense.documentOn,
        ),
        ExpenseSort.amount => b.expense.totalGross.minor.compareTo(
          a.expense.totalGross.minor,
        ),
      };
      return order != 0 ? order : a.index.compareTo(b.index);
    });
    final items = [for (final entry in indexed) entry.expense];
    Money? total;
    for (final expense in items) {
      if (expense.status == ExpenseStatus.cancelled) continue;
      total = total == null ? expense.totalGross : total + expense.totalGross;
    }
    return ExpenseListing(
      items,
      total ?? (choices == null ? null : Money(0, choices.currency)),
    );
  }

  static String _haystack(Expense expense, ChargesChoices? choices) => [
    choices?.categoryLabel(expense.categoryTermId),
    choices?.propertyName(expense.propertyId),
    expense.payeeLabel,
    expense.reference,
  ].whereType<String>().join(' ').toLowerCase();

  String get summary {
    final noun = items.length > 1 ? 'dépenses' : 'dépense';
    final amount = total;
    return amount == null
        ? '${items.length} $noun'
        : '${items.length} $noun · ${amount.text}';
  }
}
