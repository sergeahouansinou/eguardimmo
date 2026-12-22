import 'owner_rent.dart';

/// Un mois publié pour un bien : ses montants et la devise de l'agence.
class const PropertyMonth({
  required final DateTime month,
  required final RentAmounts amounts,
}) {
  static List<PropertyMonth> collect(List<RentMonth> months, String unitId) => [
    for (final entry in months)
      if (entry.block?.unit(unitId) case final unit?)
        PropertyMonth(month: entry.month, amounts: unit.amounts),
  ];
}
