import '../../../../../core/utils/formatters.dart';
import '../../../../../core/utils/json_reader.dart';

enum VisitSlot(final String key, final String label) {
  morning('morning', 'Matin'),
  afternoon('afternoon', 'Après-midi'),
  evening('evening', 'Soirée');

  static VisitSlot parse(String value) => values.firstWhere(
    (slot) => slot.key == value,
    orElse: () => throw FormatException('Créneau de visite inconnu : $value'),
  );
}

enum VisitStatus(final String key, final String label) {
  proposed('proposed', 'Proposée'),
  confirmed('confirmed', 'Confirmée'),
  rescheduleRequested('reschedule_requested', 'Report demandé'),
  done('done', 'Effectuée'),
  cancelled('cancelled', 'Annulée'),
  noShow('no_show', 'Prestataire absent');

  static VisitStatus parse(String value) => values.firstWhere(
    (status) => status.key == value,
    orElse: () => throw FormatException('Statut de visite inconnu : $value'),
  );

  bool get isOpen =>
      this == proposed || this == confirmed || this == rescheduleRequested;
}

class const InterventionVisit({
  required final String id,
  required final DateTime scheduledOn,
  required final VisitSlot slot,
  required final VisitStatus status,
  required final bool presenceRequired,
  final String? supplierPartyId,
  final DateTime? requestedOn,
  final VisitSlot? requestedSlot,
  final String? contactName,
  final String? contactPhone,
}) {
  factory InterventionVisit.fromJson(Map<String, Object?> json) {
    final requestedSlot = Json.stringOrNull(json, 'requested_slot');
    return InterventionVisit(
      id: Json.string(json, 'id'),
      supplierPartyId: Json.stringOrNull(json, 'supplier_party_id'),
      scheduledOn: Json.day(json, 'scheduled_on'),
      slot: VisitSlot.parse(Json.string(json, 'slot')),
      status: VisitStatus.parse(Json.string(json, 'status')),
      presenceRequired: Json.boolean(json, 'presence_required'),
      requestedOn: json['requested_on'] == null
          ? null
          : Json.day(json, 'requested_on'),
      requestedSlot: requestedSlot == null
          ? null
          : VisitSlot.parse(requestedSlot),
      contactName: Json.stringOrNull(json, 'contact_name'),
      contactPhone: Json.stringOrNull(json, 'contact_phone'),
    );
  }

  String get when => '${Formatters.dateLong(scheduledOn)} · ${slot.label}';

  String? get requestedWhen => requestedOn == null
      ? null
      : '${Formatters.dateLong(requestedOn!)}${requestedSlot == null ? '' : ' · ${requestedSlot!.label}'}';

  bool conflictsWith(InterventionVisit other) =>
      other.id != id &&
      status.isOpen &&
      other.status.isOpen &&
      supplierPartyId != null &&
      supplierPartyId == other.supplierPartyId &&
      slot == other.slot &&
      Formatters.isoDate(scheduledOn) == Formatters.isoDate(other.scheduledOn);
}
