import '../../../core/models/money.dart';
import '../../../core/utils/formatters.dart';
import 'owner_home.dart';
import 'owner_unit.dart';

enum PropertyFilter(final String label) {
  all('Tous'),
  let('Loués'),
  vacant('Vacants'),
  late('En retard'),
}

String floorLabel(int floor) => switch (floor) {
  < 0 => 'Sous-sol',
  0 => 'Rez-de-chaussée',
  1 => '1er étage',
  _ => '${floor}e étage',
};

/// Un bien sous mandat : la fiche de l'API des biens et, quand l'accueil le
/// connaît, son état du mois, son locataire et son loyer.
class const PropertyEntry({
  required final OwnerUnit unit,
  final HomeUnit? home,
}) {
  static List<PropertyEntry> merge(List<OwnerUnit> units, OwnerHome home) {
    final byId = {for (final unit in home.units) unit.id: unit};
    return [
      for (final unit in units) PropertyEntry(unit: unit, home: byId[unit.id]),
    ];
  }

  String get id => unit.id;

  String get title => '${unit.propertyName} · ${unit.reference}';

  String get address => unit.address.oneLine;

  UnitState? get state => home?.state;

  Money? get rent => home?.rent;

  String? get tenantName => home?.tenantName;

  String get facts => [
    if (unit.surfaceHundredths case final surface?) Formatters.surface(surface),
    unit.typeLabel,
  ].join(' · ');

  String? get tenantLine => switch (state) {
    null => null,
    UnitState.vacant => 'Aucun locataire',
    _ => tenantName,
  };

  bool matches(PropertyFilter filter, String query) {
    final inFilter = switch (filter) {
      PropertyFilter.all => true,
      PropertyFilter.let =>
        state == UnitState.occupied || state == UnitState.late,
      PropertyFilter.vacant => state == UnitState.vacant,
      PropertyFilter.late => state == UnitState.late,
    };
    if (!inFilter) return false;
    final text = query.trim().toLowerCase();
    if (text.isEmpty) return true;
    return '$title $address ${tenantName ?? ''} ${unit.typeLabel}'
        .toLowerCase()
        .contains(text);
  }
}
