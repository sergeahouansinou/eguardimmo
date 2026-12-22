import '../../../core/models/money.dart';
import 'owner_home.dart';
import 'owner_mandate.dart';
import 'owner_rent.dart';

/// L'accueil du propriétaire : l'accueil de l'API, les loyers des six derniers
/// mois (le mois en cours en dernier) et le mandat en cours.
class const OwnerDashboard({
  required final OwnerHome home,
  required final List<RentMonth> months,
  final OwnerMandate? mandate,
}) {
  RentAmounts? get current => months.last.block?.totals;

  Money get fees => current?.fees ?? Money(0, home.currency);

  Money get works => current?.works ?? Money(0, home.currency);

  Money collectedIn(RentMonth month) =>
      month.block?.totals.collected ?? Money(0, home.currency);
}
