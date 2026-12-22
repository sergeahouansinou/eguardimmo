import '../../properties/models/occupancy.dart';
import '../../properties/models/unit.dart';
import '../../properties/services/properties_service.dart';
import '../../properties/services/units_service.dart';
import '../models/unit_choice.dart';

class const UnitChoiceService(
  final PropertiesService _properties,
  final UnitsService _units,
) {
  Future<UnitChoiceData> load(String organization) async {
    final properties = await _properties.properties(
      organization,
      status: 'active',
    );
    final units = await _units.units(organization, status: 'active');
    final rentable = [
      for (final unit in units.items)
        if (!unit.isAnnex && !unit.isArchived) unit,
    ];
    final occupancies = {
      for (final entry in await _units.occupancy(organization, [
        for (final unit in rentable) unit.id,
      ]))
        entry.unitId: entry,
    };
    final byProperty = <String, List<UnitSummary>>{};
    for (final unit in rentable) {
      byProperty.putIfAbsent(unit.propertyId, () => []).add(unit);
    }
    return UnitChoiceData(
      truncated: properties.truncated || units.truncated,
      properties: [
        for (final property in properties.items)
          if (!property.isArchived)
            UnitChoiceProperty(
              property: property,
              units: [
                for (final unit
                    in byProperty[property.id] ?? const <UnitSummary>[])
                  UnitChoiceUnit(
                    unit: unit,
                    occupancy: occupancies[unit.id],
                    occupied: _occupied(occupancies[unit.id]),
                  ),
              ],
            ),
      ],
    );
  }

  static bool _occupied(Occupancy? occupancy) =>
      occupancy != null && !occupancy.vacant;
}
