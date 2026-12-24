import '../../../../core/utils/json_reader.dart';

enum PartyKind(final String key, final String label) {
  company('company', 'Société'),
  person('person', 'Personne');

  static PartyKind parse(String value) => values.firstWhere(
    (kind) => kind.key == value,
    orElse: () => throw FormatException('Type de contact inconnu : $value'),
  );
}

/// Ligne d'une recherche dans l'annuaire des contacts.
class const PartyHit({
  required final String id,
  required final String name,
  required final PartyKind kind,
  required final bool anonymized,
  final String? email,
  final String? phone,
}) {
  factory PartyHit.fromJson(Map<String, Object?> json) => PartyHit(
    id: Json.string(json, 'id'),
    name: Json.string(json, 'display_name'),
    kind: PartyKind.parse(Json.string(json, 'kind')),
    anonymized: Json.boolean(json, 'is_anonymized'),
    email: Json.stringOrNull(json, 'primary_email'),
    phone: Json.stringOrNull(json, 'primary_phone'),
  );

  String get detail => [kind.label, ?email, ?phone].join(' · ');
}

class const PartyAddress({
  required final String line1,
  required final String city,
  required final String country,
  final String? line2,
  final String? postalCode,
}) {
  factory PartyAddress.fromJson(Map<String, Object?> json) => PartyAddress(
    line1: Json.string(json, 'line1'),
    line2: Json.stringOrNull(json, 'line2'),
    postalCode: Json.stringOrNull(json, 'postal_code'),
    city: Json.string(json, 'city'),
    country: Json.string(json, 'country'),
  );

  String get oneLine => [
    line1,
    ?line2,
    [?postalCode, city].join(' '),
    country,
  ].where((part) => part.trim().isNotEmpty).join(', ');
}

/// Identité et coordonnées d'une partie, telles que les sert l'annuaire :
/// c'est la seule source des coordonnées d'un prestataire.
class const SupplierContact({
  required final String partyId,
  required final String name,
  required final PartyKind kind,
  final String? email,
  final String? phone,
  final PartyAddress? address,
  final String? siret,
}) {
  factory SupplierContact.fromJson(Map<String, Object?> json) {
    final points = [
      for (final entry in Json.list(json['contact_points'], 'contact_points'))
        Json.object(entry, 'contact_points'),
    ];
    String? primary(String type) {
      final ofType = [
        for (final point in points)
          if (Json.string(point, 'type') == type) point,
      ];
      final chosen =
          ofType.where((point) => point['is_primary'] == true).firstOrNull ??
          ofType.firstOrNull;
      return chosen == null ? null : Json.string(chosen, 'value');
    }

    final address = Json.childOrNull(json, 'address');
    String? siret;
    for (final entry in Json.list(json['identifiers'], 'identifiers')) {
      final identifier = Json.object(entry, 'identifiers');
      if (Json.string(identifier, 'scheme') == 'siret') {
        siret = Json.stringOrNull(identifier, 'value');
      }
    }
    return SupplierContact(
      partyId: Json.string(json, 'id'),
      name: Json.string(json, 'display_name'),
      kind: PartyKind.parse(Json.string(json, 'kind')),
      email: primary('email'),
      phone: primary('phone'),
      address: address == null ? null : PartyAddress.fromJson(address),
      siret: siret,
    );
  }

  bool get hasAnyContact =>
      email != null || phone != null || address != null || siret != null;
}

/// Coordonnées principales servies avec chaque prestataire (liste et fiche) :
/// type de contact, forme juridique, e-mail, téléphone et adresse.
class const SupplierContactCard({
  required final PartyKind kind,
  final String? legalForm,
  final String? email,
  final String? phone,
  final PartyAddress? address,
}) {
  factory SupplierContactCard.fromJson(Map<String, Object?> json) {
    final address = Json.childOrNull(json, 'address');
    return SupplierContactCard(
      kind: PartyKind.parse(Json.string(json, 'kind')),
      legalForm: Json.stringOrNull(json, 'legal_form'),
      email: Json.stringOrNull(json, 'email'),
      phone: Json.stringOrNull(json, 'phone'),
      address: address == null ? null : PartyAddress.fromJson(address),
    );
  }

  /// « Société · Champs-sur-Marne » : type de contact et ville.
  String get headline => [kind.label, ?address?.city].join(' · ');
}
