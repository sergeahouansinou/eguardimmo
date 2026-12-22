import '../../../core/models/money.dart';
import '../../../core/utils/json_reader.dart';
import 'tenant_lease.dart';

String _label(Map<String, String> labels, String value, String what) =>
    labels[value] ?? (throw FormatException('$what inconnu : $value'));

class const LeaseParty({
  required final String displayName,
  required final String role,
  required final bool isMe,
  required final bool jointLiability,
}) {
  static const _roles = {
    'tenant': 'Locataire',
    'guarantor': 'Garant',
    'occupant': 'Occupant',
  };

  factory LeaseParty.fromJson(Map<String, Object?> json) {
    final role = Json.string(json, 'role');
    _label(_roles, role, 'Rôle');
    return LeaseParty(
      displayName: Json.string(json, 'display_name'),
      role: role,
      isMe: Json.boolean(json, 'is_me'),
      jointLiability: Json.boolean(json, 'joint_liability'),
    );
  }

  String get roleLabel => _roles[role]!;
}

class const LeaseTermLine({
  required final String label,
  required final String? semanticKey,
  required final Money amount,
  required final bool indexed,
}) {
  factory LeaseTermLine.fromJson(Map<String, Object?> json) => LeaseTermLine(
    label:
        Json.stringOrNull(Json.childOrNull(json, 'component') ?? {}, 'label') ??
        'Composante',
    semanticKey: Json.stringOrNull(
      Json.childOrNull(json, 'component') ?? {},
      'semantic_key',
    ),
    amount: Money.fromJson(json, 'amount'),
    indexed: Json.boolean(json, 'indexed'),
  );
}

class const LeaseNotice({
  required final DateTime receivedOn,
  final DateTime? departureOn,
});

class const TenantLeaseDetail({
  required final TenantLease lease,
  required final int? durationMonths,
  required final bool tacitRenewal,
  required final String periodicity,
  required final String billingTiming,
  required final int dueDay,
  required final String? paymentMethod,
  required final DateTime? signedOn,
  required final LeaseNotice? notice,
  required final List<LeaseUnit> units,
  required final List<LeaseParty> parties,
  required final List<LeaseTermLine> terms,
}) {
  static const _periodicities = {
    'monthly': 'Mensuelle',
    'quarterly': 'Trimestrielle',
    'semiannual': 'Semestrielle',
    'annual': 'Annuelle',
  };

  static const _paymentMethods = {
    'transfer': 'Virement',
    'direct_debit': 'Prélèvement',
    'card': 'Carte bancaire',
    'cheque': 'Chèque',
    'cash': 'Espèces',
  };

  factory TenantLeaseDetail.fromJson(Map<String, Object?> json) {
    final periodicity = Json.string(json, 'periodicity');
    _label(_periodicities, periodicity, 'Périodicité');
    final paymentMethod = Json.stringOrNull(json, 'payment_method');
    if (paymentMethod != null) {
      _label(_paymentMethods, paymentMethod, 'Mode de paiement');
    }
    final notice = Json.childOrNull(json, 'notice');
    return TenantLeaseDetail(
      lease: TenantLease.fromJson(json),
      durationMonths: Json.integerOrNull(json, 'duration_months'),
      tacitRenewal: Json.boolean(json, 'tacit_renewal'),
      periodicity: periodicity,
      billingTiming: Json.string(json, 'billing_timing'),
      dueDay: Json.integer(json, 'due_day'),
      paymentMethod: paymentMethod,
      signedOn: json['signed_on'] == null ? null : Json.day(json, 'signed_on'),
      notice: notice == null
          ? null
          : LeaseNotice(
              receivedOn: Json.day(notice, 'received_on'),
              departureOn: notice['departure_on'] == null
                  ? null
                  : Json.day(notice, 'departure_on'),
            ),
      units: [
        for (final entry in Json.list(json['units'], 'lots du bail'))
          if (Json.childOrNull(Json.object(entry, 'lot du bail'), 'unit')
              case final unit?)
            LeaseUnit.fromJson(unit),
      ],
      parties: [
        for (final entry in Json.list(json['parties'], 'parties du bail'))
          LeaseParty.fromJson(Json.object(entry, 'partie du bail')),
      ],
      terms: [
        for (final entry in Json.list(json['terms'], 'conditions du bail'))
          LeaseTermLine.fromJson(Json.object(entry, 'condition du bail')),
      ],
    );
  }

  String get billingTimingLabel => switch (billingTiming) {
    'advance' => 'À échoir (payable d’avance)',
    'arrears' => 'Terme échu',
    _ => billingTiming,
  };

  Money? termByKey(String key) =>
      terms.where((t) => t.semanticKey == key).map((t) => t.amount).firstOrNull;

  bool get indexed => terms.any((t) => t.indexed);

  String get periodicityLabel => _periodicities[periodicity]!;

  String? get paymentMethodLabel =>
      paymentMethod == null ? null : _paymentMethods[paymentMethod];

  /// Total appelé à chaque période ; absent si les montants mêlent des devises.
  Money? get periodTotal {
    if (terms.isEmpty) return null;
    final currency = terms.first.amount.currency;
    if (terms.any((t) => t.amount.currency != currency)) return null;
    return terms.map((t) => t.amount).reduce((a, b) => a + b);
  }
}
