import '../../../../core/utils/json_reader.dart';

enum PartyKind(final String label, final String key) {
  person('Particulier', 'person'),
  company('Société', 'company');

  static PartyKind parse(String value) => values.firstWhere(
    (kind) => kind.key == value,
    orElse: () => throw FormatException('Type de partie inconnu : $value'),
  );
}

enum ContactType(final String label, final String key) {
  email('E-mail', 'email'),
  phone('Téléphone', 'phone');

  static ContactType parse(String value) => values.firstWhere(
    (type) => type.key == value,
    orElse: () => throw FormatException('Type de coordonnée inconnu : $value'),
  );
}

enum IdentifierScheme(final String label, final String key) {
  nationalId('Carte d’identité', 'national_id'),
  passport('Passeport', 'passport'),
  residencePermit('Titre de séjour', 'residence_permit'),
  taxId('Numéro fiscal', 'tax_id'),
  siren('SIREN', 'siren'),
  siret('SIRET', 'siret'),
  vat('TVA intracommunautaire', 'vat'),
  neq('NEQ', 'neq'),
  bce('BCE', 'bce'),
  rcsLu('RCS Luxembourg', 'rcs_lu');

  static IdentifierScheme parse(String value) => values.firstWhere(
    (scheme) => scheme.key == value,
    orElse: () => throw FormatException('Pièce inconnue : $value'),
  );

  static List<IdentifierScheme> forKind(PartyKind kind) => switch (kind) {
    PartyKind.person => const [nationalId, passport, residencePermit, taxId],
    PartyKind.company => const [siren, siret, vat, neq, bce, rcsLu],
  };
}

class const ContactPoint({
  required final String id,
  required final ContactType type,
  required final String value,
  required final bool isPrimary,
  final String? label,
}) {
  factory ContactPoint.fromJson(Map<String, Object?> json) => ContactPoint(
    id: Json.string(json, 'id'),
    type: ContactType.parse(Json.string(json, 'type')),
    value: Json.string(json, 'value'),
    label: Json.stringOrNull(json, 'label'),
    isPrimary: Json.boolean(json, 'is_primary'),
  );
}

class const PartyIdentifier({
  required final String id,
  required final IdentifierScheme scheme,
  required final String country,
  final String? value,
  final String? last4,
}) {
  factory PartyIdentifier.fromJson(Map<String, Object?> json) =>
      PartyIdentifier(
        id: Json.string(json, 'id'),
        scheme: IdentifierScheme.parse(Json.string(json, 'scheme')),
        country: Json.string(json, 'country'),
        value: Json.stringOrNull(json, 'value'),
        last4: Json.stringOrNull(json, 'last4'),
      );

  String get masked => value ?? '•••• ${last4 ?? ''}'.trim();
}

class const PartyBankAccount({
  required final String id,
  required final String ibanLast4,
  required final String holderName,
  required final DateTime validFrom,
  required final bool isActive,
  final String? bic,
  final DateTime? validTo,
}) {
  factory PartyBankAccount.fromJson(Map<String, Object?> json) =>
      PartyBankAccount(
        id: Json.string(json, 'id'),
        ibanLast4: Json.string(json, 'iban_last4'),
        bic: Json.stringOrNull(json, 'bic'),
        holderName: Json.string(json, 'holder_name'),
        validFrom: Json.day(json, 'valid_from'),
        validTo: json['valid_to'] == null ? null : Json.day(json, 'valid_to'),
        isActive: Json.boolean(json, 'is_active'),
      );
}

class const PartyAddress({
  required final String line1,
  required final String postalCode,
  required final String city,
  required final String country,
  final String? line2,
}) {
  factory PartyAddress.fromJson(Map<String, Object?> json) => PartyAddress(
    line1: Json.string(json, 'line1'),
    line2: Json.stringOrNull(json, 'line2'),
    postalCode: Json.string(json, 'postal_code'),
    city: Json.string(json, 'city'),
    country: Json.string(json, 'country'),
  );

  Map<String, Object?> toJson() => {
    'line1': line1,
    if (line2 != null && line2!.isNotEmpty) 'line2': line2,
    'postal_code': postalCode,
    'city': city,
    'country': country,
  };

  String get oneLine => [
    line1,
    ?line2,
    '$postalCode $city',
  ].where((p) => p.trim().isNotEmpty).join(', ');
}

/// Fiche complète d'un locataire (une « partie » de l'API). L'IBAN et les
/// numéros de pièce ne sortent jamais en entier du serveur.
class const TenantProfile({
  required final String id,
  required final PartyKind kind,
  required final String displayName,
  required final String language,
  required final bool hasAccount,
  required final int lockVersion,
  required final bool isAnonymized,
  required final List<String> categories,
  required final List<ContactPoint> contactPoints,
  required final List<PartyIdentifier> identifiers,
  required final List<PartyBankAccount> bankAccounts,
  final String? lastName,
  final String? firstName,
  final String? companyName,
  final DateTime? birthDate,
  final String? profession,
  final PartyAddress? address,
  final String? note,
  final DateTime? archivedAt,
}) {
  factory TenantProfile.fromJson(Map<String, Object?> json) {
    final address = Json.childOrNull(json, 'address');
    return TenantProfile(
      id: Json.string(json, 'id'),
      kind: PartyKind.parse(Json.string(json, 'kind')),
      displayName: Json.string(json, 'display_name'),
      lastName: Json.stringOrNull(json, 'last_name'),
      firstName: Json.stringOrNull(json, 'first_name'),
      companyName: Json.stringOrNull(json, 'company_name'),
      birthDate: json['birth_date'] == null
          ? null
          : Json.day(json, 'birth_date'),
      profession: Json.stringOrNull(json, 'profession'),
      address: address == null ? null : PartyAddress.fromJson(address),
      language: Json.string(json, 'language'),
      note: Json.stringOrNull(json, 'note'),
      hasAccount: Json.boolean(json, 'has_account'),
      lockVersion: Json.integer(json, 'lock_version'),
      isAnonymized: Json.boolean(json, 'is_anonymized'),
      archivedAt: Json.dateOrNull(json, 'archived_at'),
      categories: [
        for (final entry in Json.list(json['categories'], 'categories'))
          Json.string(Json.object(entry, 'catégorie'), 'label'),
      ],
      contactPoints: [
        for (final entry in Json.list(json['contact_points'], 'contacts'))
          ContactPoint.fromJson(Json.object(entry, 'coordonnée')),
      ],
      identifiers: [
        for (final entry in Json.list(json['identifiers'], 'identifiers'))
          PartyIdentifier.fromJson(Json.object(entry, 'pièce')),
      ],
      bankAccounts: [
        for (final entry in Json.list(json['bank_accounts'], 'comptes'))
          PartyBankAccount.fromJson(Json.object(entry, 'compte')),
      ],
    );
  }

  bool get isArchived => archivedAt != null;

  ContactPoint? primary(ContactType type) {
    final points = [
      for (final point in contactPoints)
        if (point.type == type) point,
    ];
    for (final point in points) {
      if (point.isPrimary) return point;
    }
    return points.firstOrNull;
  }
}
