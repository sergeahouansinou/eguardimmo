import '../../../../../core/models/money.dart';
import '../../../../../core/utils/json_reader.dart';

enum OnlineStatus(final String key, final String label) {
  pending('pending', 'En attente'),
  processing('processing', 'En cours'),
  succeeded('succeeded', 'Réussi'),
  failed('failed', 'Échoué'),
  cancelled('cancelled', 'Annulé'),
  expired('expired', 'Expiré');

  static OnlineStatus parse(String key) => values.firstWhere(
    (status) => status.key == key,
    orElse: () =>
        throw FormatException('Statut de paiement en ligne inconnu : $key'),
  );
}

class const OnlinePaymentRow({
  required final String id,
  required final DateTime createdAt,
  required final String? leaseReference,
  required final String? tenantName,
  required final String? unitLabel,
  required final String method,
  required final Money amount,
  required final OnlineStatus status,
  required final String? failureCode,
}) {
  factory OnlinePaymentRow.fromJson(Map<String, Object?> json) {
    final unit = Json.childOrNull(json, 'unit');
    final tenant = Json.childOrNull(json, 'tenant');
    final lease = Json.childOrNull(json, 'lease');
    return OnlinePaymentRow(
      id: Json.string(json, 'id'),
      createdAt: Json.date(json, 'created_at'),
      leaseReference: lease == null
          ? null
          : Json.stringOrNull(lease, 'reference'),
      tenantName: tenant == null ? null : Json.stringOrNull(tenant, 'name'),
      unitLabel: unit == null
          ? null
          : '${Json.string(unit, 'property_name')} · ${Json.string(unit, 'reference')}',
      method: Json.string(json, 'method'),
      amount: Money.fromJson(json, 'amount'),
      status: OnlineStatus.parse(Json.string(json, 'status')),
      failureCode: Json.stringOrNull(json, 'failure_code'),
    );
  }

  String get methodLabel => switch (method) {
    'card' => 'Carte',
    'direct_debit' => 'Prélèvement',
    _ => method,
  };
}
