import '../../../core/models/money.dart';
import 'owner_home.dart';
import 'owner_mandate.dart';
import 'owner_rent.dart';
import 'owner_unit.dart';

enum RentStatus(final String label) {
  paid('Payé'),
  late('En retard'),
  pending('En attente'),
}

/// La fiche d'un bien : sa fiche d'API, son état du mois à l'accueil, le
/// mandat qui le couvre et ses loyers du mois en cours.
class const PropertyDetail({
  required final OwnerUnit unit,
  required final DateTime month,
  required final String currency,
  required final String mandantName,
  final HomeUnit? home,
  final OwnerMandate? mandate,
  final UnitRent? rent,
}) {
  static OwnerMandate? coveringMandate(
    List<OwnerMandate> mandates,
    String unitId,
  ) {
    final covering = [
      for (final mandate in mandates)
        if (mandate.unit(unitId) != null) mandate,
    ]..sort((a, b) => b.startsOn.compareTo(a.startsOn));
    for (final status in const ['active', 'suspended']) {
      for (final mandate in covering) {
        if (mandate.status == status) return mandate;
      }
    }
    return covering.firstOrNull;
  }

  UnitState? get state => home?.state;

  Money? get monthlyRent => home?.rent;

  RentStatus? get rentStatus {
    final amounts = rent?.amounts;
    if (amounts == null || amounts.called.minor <= 0) return null;
    if ((rent?.arrears?.minor ?? 0) > 0) return RentStatus.late;
    return amounts.collected.minor >= amounts.called.minor
        ? RentStatus.paid
        : RentStatus.pending;
  }

  PropertyDetail withMandate(OwnerMandate? next) => PropertyDetail(
    unit: unit,
    month: month,
    currency: currency,
    mandantName: mandantName,
    home: home,
    mandate: next,
    rent: rent,
  );
}
