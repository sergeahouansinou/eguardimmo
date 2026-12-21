import '../../../../core/utils/json_reader.dart';
import 'mandate_enums.dart';
import 'mandate_terms.dart';

class const MandantRef({
  required final String id,
  required final String displayName,
  required final bool isAnonymized,
}) {
  factory MandantRef.fromJson(Map<String, Object?> json) => MandantRef(
    id: Json.string(json, 'id'),
    displayName: Json.string(json, 'display_name'),
    isAnonymized: Json.boolean(json, 'is_anonymized'),
  );
}

class const MandateUnitLine({
  required final String id,
  required final String? unitId,
  required final String? reference,
  required final String? propertyName,
  required final DateTime validFrom,
  required final DateTime? endDate,
}) {
  factory MandateUnitLine.fromJson(Map<String, Object?> json) {
    final unit = Json.childOrNull(json, 'unit');
    final property = unit == null ? null : Json.child(unit, 'property');
    return MandateUnitLine(
      id: Json.string(json, 'id'),
      unitId: unit == null ? null : Json.string(unit, 'id'),
      reference: unit == null ? null : Json.string(unit, 'reference'),
      propertyName: property == null ? null : Json.string(property, 'name'),
      validFrom: Json.day(json, 'valid_from'),
      endDate: json['end_date'] == null ? null : Json.day(json, 'end_date'),
    );
  }

  bool get isEnded => endDate != null;

  String get label => reference == null
      ? 'Lot indisponible'
      : '${propertyName ?? 'Bien'} · $reference';
}

class const Mandate({
  required final String id,
  required final String reference,
  required final MandateStatus status,
  required final MandantRef mandant,
  required final String typeLabel,
  required final String typeId,
  required final DateTime startsOn,
  required final DateTime endDate,
  required final bool tacitRenewal,
  required final String currency,
  required final List<MandateUnitLine> units,
  required final MandateTerms? terms,
  required final bool hasEndRequest,
  required final int lockVersion,
  required final DateTime? archivedAt,
}) {
  factory Mandate.fromJson(Map<String, Object?> json) {
    final type = Json.child(json, 'mandate_type');
    return Mandate(
      id: Json.string(json, 'id'),
      reference: Json.string(json, 'reference'),
      status: MandateStatus.parse(Json.string(json, 'status')),
      mandant: MandantRef.fromJson(Json.child(json, 'mandant')),
      typeLabel: Json.string(type, 'label'),
      typeId: Json.string(type, 'id'),
      startsOn: Json.day(json, 'starts_on'),
      endDate: Json.day(json, 'end_date'),
      tacitRenewal: Json.boolean(json, 'tacit_renewal'),
      currency: Json.string(json, 'currency'),
      units: [
        for (final line in Json.list(json['units'], 'lots'))
          MandateUnitLine.fromJson(Json.object(line, 'lot')),
      ],
      terms: Json.childOrNull(json, 'terms') == null
          ? null
          : MandateTerms.fromJson(Json.child(json, 'terms')),
      hasEndRequest: Json.boolean(json, 'has_end_request'),
      lockVersion: Json.integer(json, 'lock_version'),
      archivedAt: Json.dateOrNull(json, 'archived_at'),
    );
  }

  bool get isArchived => archivedAt != null;

  List<MandateUnitLine> get currentUnits => [
    for (final line in units)
      if (!line.isEnded) line,
  ];

  String get unitsText {
    final count = currentUnits.length;
    return count == 1 ? '1 lot' : '$count lots';
  }
}
