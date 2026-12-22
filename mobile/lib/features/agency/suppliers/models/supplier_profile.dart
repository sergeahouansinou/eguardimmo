import '../../../../core/utils/json_reader.dart';
import 'supplier_party.dart';

enum SupplierStatus(final String key, final String label) {
  active('active', 'Actif'),
  suspended('suspended', 'Suspendu'),
  archived('archived', 'Archivé');

  static SupplierStatus parse(String value) => values.firstWhere(
    (status) => status.key == value,
    orElse: () =>
        throw FormatException('Statut de prestataire inconnu : $value'),
  );
}

enum SupplierAction(final String path, final String label) {
  suspend('suspend', 'Suspendre'),
  activate('activate', 'Réactiver'),
  archive('archive', 'Archiver'),
}

/// Profil de travail d'un prestataire. `id` est celui du profil (chemins
/// `/suppliers/{id}`) ; `partyId` est celui de la partie (filtre des
/// interventions, assignation, documents, coordonnées).
class const SupplierProfile({
  required final String id,
  required final String partyId,
  required final String name,
  required final bool anonymized,
  required final SupplierStatus status,
  required final bool preferred,
  required final List<String> tradeTermIds,
  required final int lockVersion,
  required final DateTime createdAt,
  required final int contractsCount,
  final SupplierContactCard? contact,
  final int? paymentTermsDays,
  final String? internalNote,
  final Map<String, Object?>? customFields,
}) {
  static const unnamed = 'Prestataire sans nom';

  factory SupplierProfile.fromJson(Map<String, Object?> json) {
    final party = Json.child(json, 'party');
    final contact = Json.childOrNull(json, 'contact');
    return SupplierProfile(
      id: Json.string(json, 'id'),
      partyId: Json.string(party, 'id'),
      name: Json.stringOrNull(party, 'name') ?? unnamed,
      anonymized: party['is_anonymized'] == true,
      status: SupplierStatus.parse(Json.string(json, 'status')),
      preferred: Json.boolean(json, 'preferred'),
      paymentTermsDays: Json.integerOrNull(json, 'payment_terms_days'),
      internalNote: Json.stringOrNull(json, 'internal_note'),
      tradeTermIds: Json.strings(json, 'trade_term_ids'),
      customFields: _customFields(json['custom_fields']),
      lockVersion: Json.integer(json, 'lock_version'),
      createdAt: Json.date(json, 'created_at'),
      contractsCount: Json.integer(json, 'contracts_count'),
      contact: contact == null ? null : SupplierContactCard.fromJson(contact),
    );
  }

  static Map<String, Object?>? _customFields(Object? value) => switch (value) {
    null => null,
    final List<Object?> list when list.isEmpty => null,
    final Map<String, Object?> map => map,
    _ => throw const FormatException(
      '« custom_fields » : objet ou null attendu',
    ),
  };

  String get paymentLabel => switch (paymentTermsDays) {
    null => 'Non précisé',
    0 => 'Paiement comptant',
    final days => 'Paiement à $days j',
  };

  bool get canSuspend => status == SupplierStatus.active;

  bool get canActivate => status == SupplierStatus.suspended;

  bool get canArchive => status != SupplierStatus.archived;

  bool get canEdit => status != SupplierStatus.archived;
}

/// Corps complet d'un prestataire : le PATCH du serveur remplace tout, un
/// champ omis est remis à zéro. Les champs personnalisés lus sont renvoyés
/// tels quels pour ne rien effacer que l'application ne montre pas.
class const SupplierInput({
  required final List<String> tradeTermIds,
  required final bool preferred,
  final int? paymentTermsDays,
  final String? internalNote,
  final Map<String, Object?>? customFields,
}) {
  Map<String, Object?> toBody() => {
    'trade_term_ids': tradeTermIds,
    'preferred': preferred,
    'payment_terms_days': paymentTermsDays,
    'internal_note': internalNote,
    'custom_fields': ?customFields,
  };
}
