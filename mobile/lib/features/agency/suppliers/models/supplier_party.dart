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
    return SupplierContact(
      partyId: Json.string(json, 'id'),
      name: Json.string(json, 'display_name'),
      kind: PartyKind.parse(Json.string(json, 'kind')),
      email: primary('email'),
      phone: primary('phone'),
      address: address == null ? null : PartyAddress.fromJson(address),
    );
  }

  bool get hasAnyContact => email != null || phone != null || address != null;
}

/// Nouvelle partie créée depuis le formulaire prestataire.
class const NewParty({
  required final PartyKind kind,
  final String companyName = '',
  final String firstName = '',
  final String lastName = '',
  final String email = '',
  final String phone = '',
  final String line1 = '',
  final String postalCode = '',
  final String city = '',
  final String country = '',
}) {
  bool get hasAddress =>
      line1.isNotEmpty || postalCode.isNotEmpty || city.isNotEmpty;

  Map<String, Object?> toBody({required bool allowDuplicate}) => {
    'kind': kind.key,
    if (kind == PartyKind.company) 'company_name': companyName,
    if (kind == PartyKind.person) ...{
      'last_name': lastName,
      if (firstName.isNotEmpty) 'first_name': firstName,
    },
    'contact_points': [
      if (email.isNotEmpty) {'type': 'email', 'value': email, 'primary': true},
      if (phone.isNotEmpty) {'type': 'phone', 'value': phone, 'primary': true},
    ],
    if (hasAddress)
      'address': {
        'line1': line1,
        if (postalCode.isNotEmpty) 'postal_code': postalCode,
        'city': city,
        'country': country,
      },
    if (allowDuplicate) 'allow_duplicate': true,
  };

  String get fingerprint => toBody(allowDuplicate: false).toString();
}
