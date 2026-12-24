import '../../../core/utils/json_reader.dart';

class const TenantInspection({
  required final String id,
  required final String leaseId,
  required final String kind,
  required final DateTime performedOn,
  required final String performedBy,
}) {
  factory TenantInspection.fromJson(Map<String, Object?> json) =>
      TenantInspection(
        id: Json.string(json, 'id'),
        leaseId: Json.string(json, 'lease_id'),
        kind: Json.string(json, 'kind'),
        performedOn: Json.day(json, 'performed_on'),
        performedBy: Json.string(json, 'performed_by'),
      );

  String get label =>
      kind == 'exit' ? 'État des lieux de sortie' : 'État des lieux d’entrée';

  String get performerLabel => switch (performedBy) {
    'agent' => 'Réalisé par l’agence',
    'bailiff' => 'Réalisé par un commissaire de justice',
    _ => 'Réalisé entre les parties',
  };
}
