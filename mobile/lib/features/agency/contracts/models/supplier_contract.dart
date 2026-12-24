import '../../../../core/models/money.dart';
import '../../../../core/utils/json_reader.dart';

enum ContractStatus(final String key, final String label) {
  draft('draft', 'Brouillon'),
  active('active', 'Actif'),
  expired('expired', 'Expiré'),
  terminated('terminated', 'Résilié'),
  renewed('renewed', 'Renouvelé');

  static ContractStatus parse(String value) => values.firstWhere(
    (status) => status.key == value,
    orElse: () => throw FormatException('Statut de contrat inconnu : $value'),
  );
}

enum ContractFrequency(final String key, final String label, final String per) {
  once('once', 'Ponctuel', 'une seule fois'),
  weekly('weekly', 'Hebdomadaire', 'par semaine'),
  biweekly('biweekly', 'Toutes les 2 semaines', 'toutes les 2 semaines'),
  monthly('monthly', 'Mensuel', 'par mois'),
  quarterly('quarterly', 'Trimestriel', 'par trimestre'),
  semiannual('semiannual', 'Semestriel', 'par semestre'),
  annual('annual', 'Annuel', 'par an');

  static ContractFrequency parse(String value) => values.firstWhere(
    (frequency) => frequency.key == value,
    orElse: () =>
        throw FormatException('Fréquence de contrat inconnue : $value'),
  );
}

class const ContractSupplier({
  required final String id,
  required final String partyId,
  required final bool anonymized,
  final String? name,
}) {
  static const unnamed = 'Fournisseur sans nom';

  factory ContractSupplier.fromJson(Map<String, Object?> json) =>
      ContractSupplier(
        id: Json.string(json, 'id'),
        partyId: Json.string(json, 'party_id'),
        name: Json.stringOrNull(json, 'name'),
        anonymized: Json.boolean(json, 'is_anonymized'),
      );

  String get label => name ?? unnamed;
}

class const ContractProperty({required final String id, final String? name}) {
  static const unnamed = 'Bien sans nom';

  factory ContractProperty.fromJson(Map<String, Object?> json) =>
      ContractProperty(
        id: Json.string(json, 'id'),
        name: Json.stringOrNull(json, 'name'),
      );

  String get label => name ?? unnamed;
}

class const ContractDocument({
  required final String name,
  required final String mime,
  required final int sizeBytes,
}) {
  factory ContractDocument.fromJson(Map<String, Object?> json) =>
      ContractDocument(
        name: Json.string(json, 'name'),
        mime: Json.string(json, 'mime'),
        sizeBytes: Json.integer(json, 'size_bytes'),
      );
}

/// Contrat fournisseur tel que le sert l'API : statut, référence, devise et
/// l'alerte « expire bientôt » sont ceux du serveur, rien n'est recalculé.
class const SupplierContract({
  required final String id,
  required final String reference,
  required final String title,
  required final ContractStatus status,
  required final ContractFrequency frequency,
  required final Money amount,
  required final DateTime startsOn,
  required final bool autoRenew,
  required final bool expiresSoon,
  required final ContractSupplier supplier,
  required final DateTime createdAt,
  required final int lockVersion,
  final String? description,
  final DateTime? endsOn,
  final int? renewalNoticeDays,
  final String? contactName,
  final ContractProperty? property,
  final ContractDocument? document,
  final String? renewsContractId,
  final String? createdByName,
  final DateTime? terminatedAt,
}) {
  factory SupplierContract.fromJson(Map<String, Object?> json) {
    final property = Json.childOrNull(json, 'property');
    final document = Json.childOrNull(json, 'document');
    final createdBy = Json.childOrNull(json, 'created_by');
    return SupplierContract(
      id: Json.string(json, 'id'),
      reference: Json.string(json, 'reference'),
      title: Json.string(json, 'title'),
      description: Json.stringOrNull(json, 'description'),
      status: ContractStatus.parse(Json.string(json, 'status')),
      frequency: ContractFrequency.parse(Json.string(json, 'frequency')),
      amount: Money(
        Json.integer(json, 'amount_minor'),
        Json.string(json, 'currency'),
      ),
      startsOn: Json.day(json, 'starts_on'),
      endsOn: json['ends_on'] == null ? null : Json.day(json, 'ends_on'),
      autoRenew: Json.boolean(json, 'auto_renew'),
      renewalNoticeDays: Json.integerOrNull(json, 'renewal_notice_days'),
      expiresSoon: Json.boolean(json, 'expires_soon'),
      contactName: Json.stringOrNull(json, 'contact_name'),
      supplier: ContractSupplier.fromJson(Json.child(json, 'supplier')),
      property: property == null ? null : ContractProperty.fromJson(property),
      document: document == null ? null : ContractDocument.fromJson(document),
      renewsContractId: Json.stringOrNull(json, 'renews_contract_id'),
      createdByName: createdBy == null
          ? null
          : Json.stringOrNull(createdBy, 'name'),
      terminatedAt: Json.dateOrNull(json, 'terminated_at'),
      createdAt: Json.date(json, 'created_at'),
      lockVersion: Json.integer(json, 'lock_version'),
    );
  }

  bool get isDraft => status == ContractStatus.draft;

  bool get isActive => status == ContractStatus.active;

  bool get canEdit => isDraft || isActive;

  bool get canRenew =>
      status == ContractStatus.active || status == ContractStatus.expired;

  String get propertyLabel => property?.label ?? 'Contrat général';
}
