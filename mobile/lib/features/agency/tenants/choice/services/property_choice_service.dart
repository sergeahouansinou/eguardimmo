import '../../../properties/services/properties_service.dart';
import '../../../properties/services/units_service.dart';
import '../models/choice_property.dart';

/// Biens actifs de l'agence et nombre d'unités libres de chacun, d'après
/// l'occupation des unités (hors annexes).
class const PropertyChoiceService(
  final PropertiesService _properties,
  final UnitsService _units,
) {
  Future<ChoiceData> load(String organization) async {
    final properties = await _properties.properties(
      organization,
      status: 'active',
    );
    final units = await _units.units(organization, status: 'active');
    final roots = [
      for (final unit in units.items)
        if (!unit.isAnnex) unit,
    ];
    final occupancy = await _units.occupancy(organization, [
      for (final unit in roots) unit.id,
    ]);
    final vacant = {
      for (final entry in occupancy)
        if (entry.vacant) entry.unitId,
    };
    return ChoiceData(
      truncated: properties.truncated || units.truncated,
      properties: [
        for (final property in properties.items)
          ChoiceProperty.of(
            property,
            units.truncated
                ? property.activeUnitsCount
                : roots.where((unit) => unit.propertyId == property.id).length,
            roots
                .where(
                  (unit) =>
                      unit.propertyId == property.id &&
                      vacant.contains(unit.id),
                )
                .length,
          ),
      ],
    );
  }
}
