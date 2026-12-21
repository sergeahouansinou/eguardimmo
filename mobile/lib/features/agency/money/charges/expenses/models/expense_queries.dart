import '../../../../../../core/utils/formatters.dart';
import '../../common/models/charges_enums.dart';

/// Filtres de la vue d'ensemble, envoyés au serveur. Les bornes de période
/// sont des jours inclus.
class const ExpensesQuery({
  final String tab = 'all',
  final String? propertyId,
  final String? categoryId,
  final ExpenseSettlement? settlement,
  final DateTime? from,
  final DateTime? to,
}) {
  static const perPage = 100;

  Map<String, Object?> toQuery() => {
    if (tab != 'all') 'tab': tab,
    'property': ?propertyId,
    'category': ?categoryId,
    'settlement': ?settlement?.key,
    if (from != null) 'from': Formatters.isoDate(from!),
    if (to != null) 'to': Formatters.isoDate(to!),
    'sort': 'date',
    'direction': 'desc',
    'per_page': perPage,
  };

  bool get hasFilters =>
      propertyId != null ||
      categoryId != null ||
      settlement != null ||
      from != null ||
      to != null;
}

/// Filtres du registre complet (liste par curseur). `to` est une borne
/// exclusive côté serveur : le jour suivant le dernier jour voulu.
class const RegisterQuery({
  final ExpenseStatus? status,
  final ExpenseSettlement? settlement,
  final String? propertyId,
  final DateTime? from,
  final DateTime? toInclusive,
}) {
  Map<String, Object?> toQuery() => {
    'status': ?status?.key,
    'settlement': ?settlement?.key,
    'property_id': ?propertyId,
    if (from != null) 'from': Formatters.isoDate(from!),
    if (toInclusive != null)
      'to': Formatters.isoDate(toInclusive!.add(const Duration(days: 1))),
  };

  RegisterQuery copyWith({
    ExpenseStatus? status,
    bool clearStatus = false,
    ExpenseSettlement? settlement,
    bool clearSettlement = false,
    String? propertyId,
    bool clearProperty = false,
    DateTime? from,
    bool clearFrom = false,
    DateTime? toInclusive,
    bool clearTo = false,
  }) => RegisterQuery(
    status: clearStatus ? null : status ?? this.status,
    settlement: clearSettlement ? null : settlement ?? this.settlement,
    propertyId: clearProperty ? null : propertyId ?? this.propertyId,
    from: clearFrom ? null : from ?? this.from,
    toInclusive: clearTo ? null : toInclusive ?? this.toInclusive,
  );
}
