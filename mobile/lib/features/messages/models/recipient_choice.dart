import '../../../core/utils/json_reader.dart';

/// Fiche locataire ou mandant proposée comme destinataire d'un nouveau fil.
/// Le serveur n'indique pas si elle a un compte joignable : le refus
/// `recipient_not_found` n'arrive qu'à l'envoi.
class const RecipientChoice({
  required final String partyId,
  required final String name,
  final String? detail,
  final String? mandateId,
  final String? mandateReference,
}) {
  /// Ligne de `GET …/reporting/tenants` : `id` est la fiche.
  factory RecipientChoice.fromTenant(Map<String, Object?> json) {
    final lease = Json.childOrNull(json, 'lease');
    final count = Json.integer(json, 'leases_count');
    return RecipientChoice(
      partyId: Json.string(json, 'id'),
      name: Json.string(json, 'display_name'),
      detail: lease == null
          ? 'Sans bail'
          : count > 1
          ? '$count baux'
          : 'Bail ${Json.stringOrNull(lease, 'reference') ?? ''}'.trim(),
    );
  }

  /// Ligne de `GET …/reporting/mandants` : la fiche est dans `mandant`, le
  /// mandat principal dans `mandate`.
  factory RecipientChoice.fromMandant(Map<String, Object?> json) {
    final mandant = Json.child(json, 'mandant');
    final mandate = Json.child(json, 'mandate');
    final reference = Json.stringOrNull(mandate, 'reference');
    return RecipientChoice(
      partyId: Json.string(mandant, 'id'),
      name: Json.string(mandant, 'display_name'),
      detail: reference == null ? null : 'Mandat $reference',
      mandateId: Json.string(mandate, 'id'),
      mandateReference: reference,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RecipientChoice && other.partyId == partyId;

  @override
  int get hashCode => partyId.hashCode;
}

/// Bail d'un locataire (`GET …/reporting/leases?tenant=`).
class const LeaseChoice({
  required final String id,
  required final String reference,
  final String? place,
}) {
  factory LeaseChoice.fromJson(Map<String, Object?> json) {
    final unit = Json.childOrNull(json, 'unit');
    final property = unit == null ? null : Json.childOrNull(unit, 'property');
    return LeaseChoice(
      id: Json.string(json, 'id'),
      reference: Json.stringOrNull(json, 'reference') ?? 'Bail',
      place: property == null ? null : Json.stringOrNull(property, 'name'),
    );
  }

  String get label => place == null ? reference : '$reference · $place';

  @override
  bool operator ==(Object other) => other is LeaseChoice && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

class const RecipientPage({
  required final List<RecipientChoice> items,
  required final bool hasMore,
}) {}
