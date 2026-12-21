import '../../../../core/utils/json_reader.dart';

enum VatRegime(final String wire, final String label) {
  normal('normal', 'Normal'),
  franchise('franchise', 'Franchise en base');

  static VatRegime fromWire(String wire) {
    for (final regime in values) {
      if (regime.wire == wire) return regime;
    }
    throw FormatException('« vat_regime » : valeur inconnue « $wire »');
  }
}

class const LegalAddress({
  required final String line1,
  required final String? line2,
  required final String postalCode,
  required final String city,
  required final String country,
}) {
  factory LegalAddress.fromJson(Map<String, Object?> json) => LegalAddress(
    line1: Json.string(json, 'line1'),
    line2: Json.stringOrNull(json, 'line2'),
    postalCode: Json.string(json, 'postal_code'),
    city: Json.string(json, 'city'),
    country: Json.string(json, 'country'),
  );

  Map<String, Object?> toJson() => {
    'line1': line1,
    'line2': line2,
    'postal_code': postalCode,
    'city': city,
    'country': country,
  };
}

/// Identité légale et coordonnées de l'agence. L'écriture remplace tout : un
/// champ facultatif absent du corps repasse à null côté serveur, donc
/// [toJson] renvoie toujours chaque champ connu. Les montants sont en unités
/// mineures (entiers), dans la devise du pays de l'agence.
class const LegalIdentity({
  required final String legalName,
  required final LegalAddress address,
  required final String? phone,
  required final String? contactEmail,
  required final String siren,
  required final String? siret,
  required final String? vatNumber,
  required final String? legalForm,
  required final int? shareCapital,
  required final String? registryCity,
  required final String? professionalCardNumber,
  required final String? professionalCardIssuer,
  required final String? guaranteeProvider,
  required final int? guaranteeAmount,
  required final VatRegime vatRegime,
  required final bool vatOnDebits,
  required final int? paymentTermsDays,
}) {
  factory LegalIdentity.fromJson(Map<String, Object?> json) => LegalIdentity(
    legalName: Json.string(json, 'legal_name'),
    address: LegalAddress.fromJson(Json.child(json, 'address')),
    phone: Json.stringOrNull(json, 'phone'),
    contactEmail: Json.stringOrNull(json, 'contact_email'),
    siren: Json.string(json, 'siren'),
    siret: Json.stringOrNull(json, 'siret'),
    vatNumber: Json.stringOrNull(json, 'vat_number'),
    legalForm: Json.stringOrNull(json, 'legal_form'),
    shareCapital: _amount(json, 'share_capital'),
    registryCity: Json.stringOrNull(json, 'registry_city'),
    professionalCardNumber: Json.stringOrNull(json, 'professional_card_number'),
    professionalCardIssuer: Json.stringOrNull(json, 'professional_card_issuer'),
    guaranteeProvider: Json.stringOrNull(json, 'guarantee_provider'),
    guaranteeAmount: _amount(json, 'guarantee_amount'),
    vatRegime: VatRegime.fromWire(Json.string(json, 'vat_regime')),
    vatOnDebits: Json.boolean(json, 'vat_on_debits'),
    paymentTermsDays: Json.integerOrNull(json, 'payment_terms_days'),
  );

  /// Première saisie : seuls les champs obligatoires du serveur sont connus.
  factory LegalIdentity.initial({
    required String legalName,
    required LegalAddress address,
    required String siren,
  }) => LegalIdentity(
    legalName: legalName,
    address: address,
    phone: null,
    contactEmail: null,
    siren: siren,
    siret: null,
    vatNumber: null,
    legalForm: null,
    shareCapital: null,
    registryCity: null,
    professionalCardNumber: null,
    professionalCardIssuer: null,
    guaranteeProvider: null,
    guaranteeAmount: null,
    vatRegime: VatRegime.normal,
    vatOnDebits: false,
    paymentTermsDays: null,
  );

  static int? _amount(Map<String, Object?> json, String key) {
    final money = Json.childOrNull(json, key);
    if (money == null) return null;
    Json.string(money, 'currency');
    return Json.integer(money, 'amount');
  }

  LegalIdentity withCompany({
    required String legalName,
    required String? legalForm,
    required String siren,
    required String? siret,
    required String? registryCity,
    required int? shareCapital,
  }) => LegalIdentity(
    legalName: legalName,
    address: address,
    phone: phone,
    contactEmail: contactEmail,
    siren: siren,
    siret: siret,
    vatNumber: vatNumber,
    legalForm: legalForm,
    shareCapital: shareCapital,
    registryCity: registryCity,
    professionalCardNumber: professionalCardNumber,
    professionalCardIssuer: professionalCardIssuer,
    guaranteeProvider: guaranteeProvider,
    guaranteeAmount: guaranteeAmount,
    vatRegime: vatRegime,
    vatOnDebits: vatOnDebits,
    paymentTermsDays: paymentTermsDays,
  );

  LegalIdentity withAddress(LegalAddress address) => LegalIdentity(
    legalName: legalName,
    address: address,
    phone: phone,
    contactEmail: contactEmail,
    siren: siren,
    siret: siret,
    vatNumber: vatNumber,
    legalForm: legalForm,
    shareCapital: shareCapital,
    registryCity: registryCity,
    professionalCardNumber: professionalCardNumber,
    professionalCardIssuer: professionalCardIssuer,
    guaranteeProvider: guaranteeProvider,
    guaranteeAmount: guaranteeAmount,
    vatRegime: vatRegime,
    vatOnDebits: vatOnDebits,
    paymentTermsDays: paymentTermsDays,
  );

  LegalIdentity withContact({
    required String? phone,
    required String? contactEmail,
  }) => LegalIdentity(
    legalName: legalName,
    address: address,
    phone: phone,
    contactEmail: contactEmail,
    siren: siren,
    siret: siret,
    vatNumber: vatNumber,
    legalForm: legalForm,
    shareCapital: shareCapital,
    registryCity: registryCity,
    professionalCardNumber: professionalCardNumber,
    professionalCardIssuer: professionalCardIssuer,
    guaranteeProvider: guaranteeProvider,
    guaranteeAmount: guaranteeAmount,
    vatRegime: vatRegime,
    vatOnDebits: vatOnDebits,
    paymentTermsDays: paymentTermsDays,
  );

  LegalIdentity withTax({
    required String? vatNumber,
    required VatRegime vatRegime,
    required bool vatOnDebits,
    required int? paymentTermsDays,
  }) => LegalIdentity(
    legalName: legalName,
    address: address,
    phone: phone,
    contactEmail: contactEmail,
    siren: siren,
    siret: siret,
    vatNumber: vatNumber,
    legalForm: legalForm,
    shareCapital: shareCapital,
    registryCity: registryCity,
    professionalCardNumber: professionalCardNumber,
    professionalCardIssuer: professionalCardIssuer,
    guaranteeProvider: guaranteeProvider,
    guaranteeAmount: guaranteeAmount,
    vatRegime: vatRegime,
    vatOnDebits: vatOnDebits,
    paymentTermsDays: paymentTermsDays,
  );

  LegalIdentity withProfessional({
    required String? cardNumber,
    required String? cardIssuer,
    required String? guaranteeProvider,
    required int? guaranteeAmount,
  }) => LegalIdentity(
    legalName: legalName,
    address: address,
    phone: phone,
    contactEmail: contactEmail,
    siren: siren,
    siret: siret,
    vatNumber: vatNumber,
    legalForm: legalForm,
    shareCapital: shareCapital,
    registryCity: registryCity,
    professionalCardNumber: cardNumber,
    professionalCardIssuer: cardIssuer,
    guaranteeProvider: guaranteeProvider,
    guaranteeAmount: guaranteeAmount,
    vatRegime: vatRegime,
    vatOnDebits: vatOnDebits,
    paymentTermsDays: paymentTermsDays,
  );

  Map<String, Object?> toJson() => {
    'legal_name': legalName,
    'address': address.toJson(),
    'phone': phone,
    'contact_email': contactEmail,
    'siren': siren,
    'siret': siret,
    'vat_number': vatNumber,
    'legal_form': legalForm,
    'share_capital': shareCapital,
    'registry_city': registryCity,
    'professional_card_number': professionalCardNumber,
    'professional_card_issuer': professionalCardIssuer,
    'guarantee_provider': guaranteeProvider,
    'guarantee_amount': guaranteeAmount,
    'vat_regime': vatRegime.wire,
    'vat_on_debits': vatOnDebits,
    'payment_terms_days': paymentTermsDays,
  };
}
