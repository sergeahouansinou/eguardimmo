import '../../../../core/utils/json_reader.dart';
import 'planning_enums.dart';

/// Visite d'une intervention telle que la liste des interventions la porte :
/// jour et créneau (pas d'heure), prestataire de l'intervention.
class const InterventionVisit({
  required final String interventionId,
  required final String reference,
  required final String title,
  required final String visitId,
  required final DateTime day,
  required final DaySlot slot,
  required final VisitStatus status,
  final String? location,
  final String? supplierId,
  final String? supplierName,
}) {
  /// Les visites annulées ne comptent pas dans l'agenda.
  static List<InterventionVisit> fromIntervention(Map<String, Object?> json) {
    final unit = Json.childOrNull(json, 'unit');
    final property = Json.childOrNull(json, 'property');
    final supplier = Json.childOrNull(json, 'supplier');
    final location = unit != null
        ? '${Json.string(unit, 'property_name')} · ${Json.string(unit, 'reference')}'
        : property == null
        ? null
        : Json.string(property, 'name');
    return [
      for (final entry in Json.list(json['visits'], 'visits'))
        InterventionVisit(
          interventionId: Json.string(json, 'id'),
          reference: Json.string(json, 'reference'),
          title: Json.string(json, 'title'),
          location: location,
          supplierId: supplier == null ? null : Json.string(supplier, 'id'),
          supplierName: supplier == null
              ? null
              : Json.stringOrNull(supplier, 'name'),
          visitId: Json.string(Json.object(entry, 'visite'), 'id'),
          day: Json.day(Json.object(entry, 'visite'), 'scheduled_on'),
          slot: DaySlot.parse(
            Json.string(Json.object(entry, 'visite'), 'slot'),
          ),
          status: VisitStatus.parse(
            Json.string(Json.object(entry, 'visite'), 'status'),
          ),
        ),
    ];
  }

  bool get isCancelled => status == VisitStatus.cancelled;
}
