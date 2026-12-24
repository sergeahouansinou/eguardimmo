import '../../../../core/display/list_display_options.dart';
import '../../properties/models/occupancy.dart';
import '../../properties/models/property.dart';
import '../../properties/models/unit.dart';
import '../../shared/lookup_models.dart';

/// Un logement proposé au choix, avec son état d'occupation du jour.
class const UnitChoiceUnit({
  required final UnitSummary unit,
  required final bool occupied,
  final Occupancy? occupancy,
}) {
  String get id => unit.id;
  bool get free => !occupied;
  String get name => unit.type.label;

  String get detail {
    final rooms = unit.characteristics['rooms'];
    final surface = unit.surfaceHundredths;
    return [
      unit.reference,
      if (rooms is int && rooms > 0) '$rooms pièce${rooms > 1 ? 's' : ''}',
      if (surface != null && surface > 0) _surface(surface),
    ].join(' · ');
  }

  static String _surface(int hundredths) {
    final value = hundredths / 100;
    final text = value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');
    return '${text.replaceAll('.', ',')} m²';
  }

  DateTime? get busyUntil => occupancy?.lease?.endDate;
  DateTime? get busySince => occupancy?.since ?? occupancy?.lease?.startsOn;

  UnitOption toOption() => UnitOption(
    id: unit.id,
    reference: unit.reference,
    propertyId: unit.propertyId,
    propertyName: unit.propertyName,
    typeLabel: unit.type.label,
  );

  String get searchText => ListDisplaySpec.fold(
    [unit.reference, unit.type.label, unit.propertyName].join(' '),
  );
}

/// Un bien et ses logements louables (annexes et archivés exclus).
class const UnitChoiceProperty({
  required final PropertySummary property,
  required final List<UnitChoiceUnit> units,
}) {
  String get id => property.id;
  String get name => property.name;
  String get address => property.address.oneLine;
  int get freeCount => units.where((unit) => unit.free).length;
  bool get hasNoUnit => units.isEmpty;
  bool get full => units.isNotEmpty && freeCount == 0;
}

class const UnitChoiceData({
  required final List<UnitChoiceProperty> properties,
  final bool truncated = false,
}) {
  int get total => properties.fold(0, (sum, p) => sum + p.units.length);
  int get freeTotal => properties.fold(0, (sum, p) => sum + p.freeCount);
}
