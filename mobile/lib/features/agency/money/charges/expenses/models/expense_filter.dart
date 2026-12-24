import '../../common/models/charges_enums.dart';
import 'expense_queries.dart';

enum ExpenseSort(final String label) {
  recent('Plus récentes'),
  amount('Montant'),
  oldest('Plus anciennes'),
}

/// Filtres de la liste : statut, règlement, bien et période partent au
/// serveur ; le tri et la recherche restent à l'affichage.
class const ExpenseFilter({
  final String? propertyId,
  final ExpenseStatus? status,
  final ExpenseSettlement? settlement,
  final DateTime? from,
  final DateTime? to,
  final ExpenseSort sort = ExpenseSort.recent,
}) {
  static const none = ExpenseFilter();

  int get activeCount => [
    propertyId != null,
    status != null,
    settlement != null,
    from != null,
    to != null,
    sort != ExpenseSort.recent,
  ].where((active) => active).length;

  bool get isActive => activeCount > 0;

  bool get datesInverted => from != null && to != null && from!.isAfter(to!);

  RegisterQuery get query => RegisterQuery(
    status: status,
    settlement: settlement,
    propertyId: propertyId,
    from: from,
    toInclusive: to,
  );
}
