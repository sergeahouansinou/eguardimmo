import '../../../../core/utils/json_reader.dart';
import '../../equipment/models/equipment.dart';
import '../../planning/models/planning_member.dart';
import 'form_references.dart';

enum NewKind(final String label, final String done) {
  intervention('Intervention', 'Intervention créée avec succès'),
  equipment('Équipement', 'Équipement créé avec succès'),
  plan('Plan', 'Plan créé avec succès'),
}

class const PropertyOption({
  required final String id,
  required final String name,
  final String? city,
}) {
  factory PropertyOption.fromJson(Map<String, Object?> json) {
    final address = Json.childOrNull(json, 'address');
    return PropertyOption(
      id: Json.string(json, 'id'),
      name: Json.string(json, 'name'),
      city: address == null ? null : Json.stringOrNull(address, 'city'),
    );
  }

  String get title => city == null ? name : '$name · $city';
}

class const MaintenanceReferences({
  required final List<NatureTerm> natures,
  required final List<UnitOption> units,
  required final List<PropertyOption> properties,
  required final List<Equipment> equipment,
  required final List<PlanningMember> members,
}) {}

/// Date saisie `JJ/MM/AAAA` : jamais d'interprétation approximative.
abstract final class DayInput() {
  static final _pattern = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$');

  static DateTime? parse(String text) {
    final match = _pattern.firstMatch(text.trim());
    if (match == null) return null;
    final day = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final year = int.parse(match.group(3)!);
    final date = DateTime(year, month, day);
    final valid = date.day == day && date.month == month && date.year == year;
    return valid ? date : null;
  }
}
