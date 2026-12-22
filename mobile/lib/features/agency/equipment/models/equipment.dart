import '../../../../core/utils/json_reader.dart';
import '../../models/agency_intervention.dart';

enum EquipmentCategory(final String key, final String label) {
  plumbing('plumbing', 'Plomberie'),
  electrical('electrical', 'Électricité'),
  hvac('hvac', 'CVC'),
  elevator('elevator', 'Ascenseur'),
  fireSafety('fire_safety', 'Sécurité incendie'),
  security('security', 'Sécurité'),
  appliance('appliance', 'Électroménager'),
  structure('structure', 'Structure'),
  other('other', 'Autre');

  static EquipmentCategory parse(String value) => values.firstWhere(
    (category) => category.key == value,
    orElse: () =>
        throw FormatException('Catégorie d’équipement inconnue : $value'),
  );
}

enum EquipmentStatus(final String key, final String label) {
  operational('operational', 'Opérationnel'),
  needsMaintenance('needs_maintenance', 'À maintenir'),
  underRepair('under_repair', 'En réparation'),
  outOfService('out_of_service', 'Hors service');

  static EquipmentStatus parse(String value) => values.firstWhere(
    (status) => status.key == value,
    orElse: () => throw FormatException('Statut d’équipement inconnu : $value'),
  );
}

class const Equipment({
  required final String id,
  required final String reference,
  required final String name,
  required final EquipmentCategory category,
  required final EquipmentStatus status,
  required final String propertyId,
  required final String propertyName,
  required final int lockVersion,
  final String? brand,
  final String? model,
  final String? serialNumber,
  final String? unitReference,
  final DateTime? installedOn,
  final DateTime? warrantyEndsOn,
  final DateTime? lastMaintenanceOn,
  final DateTime? nextMaintenanceOn,
  final String? notes,
}) {
  factory Equipment.fromJson(Map<String, Object?> json) {
    final property = Json.child(json, 'property');
    final unit = Json.childOrNull(json, 'unit');
    return Equipment(
      id: Json.string(json, 'id'),
      reference: Json.string(json, 'reference'),
      name: Json.string(json, 'name'),
      brand: Json.stringOrNull(json, 'brand'),
      model: Json.stringOrNull(json, 'model'),
      serialNumber: Json.stringOrNull(json, 'serial_number'),
      category: EquipmentCategory.parse(Json.string(json, 'category')),
      status: EquipmentStatus.parse(Json.string(json, 'status')),
      propertyId: Json.string(property, 'id'),
      propertyName: Json.string(property, 'name'),
      unitReference: unit == null ? null : Json.string(unit, 'reference'),
      installedOn: _day(json, 'installed_on'),
      warrantyEndsOn: _day(json, 'warranty_ends_on'),
      lastMaintenanceOn: _day(json, 'last_maintenance_on'),
      nextMaintenanceOn: _day(json, 'next_maintenance_on'),
      notes: Json.stringOrNull(json, 'notes'),
      lockVersion: Json.integer(json, 'lock_version'),
    );
  }

  static DateTime? _day(Map<String, Object?> json, String key) =>
      json[key] == null ? null : Json.day(json, key);

  String get locationLabel =>
      unitReference == null ? propertyName : '$propertyName · $unitReference';
}

class const EquipmentIntervention({
  required final String id,
  required final String reference,
  required final String title,
  required final InterventionStatus status,
  required final DateTime reportedOn,
  final DateTime? dueOn,
}) {
  factory EquipmentIntervention.fromJson(Map<String, Object?> json) =>
      EquipmentIntervention(
        id: Json.string(json, 'id'),
        reference: Json.string(json, 'reference'),
        title: Json.string(json, 'title'),
        status: InterventionStatus.parse(Json.string(json, 'status')),
        reportedOn: Json.day(json, 'reported_on'),
        dueOn: json['due_on'] == null ? null : Json.day(json, 'due_on'),
      );

  DateTime get date => dueOn ?? reportedOn;
}

class const EquipmentDetail({
  required final Equipment equipment,
  required final List<EquipmentIntervention> interventions,
}) {
  factory EquipmentDetail.fromJson(Map<String, Object?> json) =>
      EquipmentDetail(
        equipment: Equipment.fromJson(json),
        interventions: [
          for (final entry in Json.list(json['interventions'], 'interventions'))
            EquipmentIntervention.fromJson(Json.object(entry, 'intervention')),
        ],
      );
}
