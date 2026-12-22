import '../../../../core/utils/json_reader.dart';

/// Identité légale facturée : lecture seule depuis l'abonnement, la
/// modification passe par les paramètres de l'agence.
class const BillingIdentity({
  required final String legalName,
  required final String? vatNumber,
  required final String? contactEmail,
}) {
  factory BillingIdentity.fromJson(Map<String, Object?> json) =>
      BillingIdentity(
        legalName: Json.string(json, 'legal_name'),
        vatNumber: Json.stringOrNull(json, 'vat_number'),
        contactEmail: Json.stringOrNull(json, 'contact_email'),
      );
}
