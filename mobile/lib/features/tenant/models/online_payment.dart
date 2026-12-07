import '../../../core/models/money.dart';
import '../../../core/utils/json_reader.dart';

enum OnlineMethod(final String label) {
  card('Carte bancaire'),
  directDebit('Prélèvement SEPA');

  static OnlineMethod parse(String value) => switch (value) {
    'card' => card,
    'direct_debit' => directDebit,
    _ => throw FormatException('Moyen de paiement en ligne inconnu : $value'),
  };

  String get wire => switch (this) {
    card => 'card',
    directDebit => 'direct_debit',
  };
}

/// `pending` et `processing` : le prestataire n'a pas encore tranché. Ce
/// n'est ni un succès ni un échec, l'écran le dit tel quel.
enum OnlinePaymentStatus(final String label) {
  pending('En attente de paiement'),
  processing('En cours de confirmation'),
  succeeded('Paiement confirmé'),
  failed('Paiement refusé'),
  cancelled('Paiement annulé'),
  expired('Paiement expiré');

  static OnlinePaymentStatus parse(String value) => switch (value) {
    'pending' => pending,
    'processing' => processing,
    'succeeded' => succeeded,
    'failed' => failed,
    'cancelled' => cancelled,
    'expired' => expired,
    _ => throw FormatException('Statut de paiement en ligne inconnu : $value'),
  };

  bool get isLive => this == pending || this == processing;
}

class const PayableInstallment({
  required final String id,
  required final DateTime dueDate,
  required final Money remaining,
}) {
  factory PayableInstallment.fromJson(Map<String, Object?> json) =>
      PayableInstallment(
        id: Json.string(json, 'id'),
        dueDate: Json.day(json, 'due_date'),
        remaining: Money.fromJson(json, 'remaining'),
      );
}

class const PaymentOptions({
  required final bool available,
  required final String? unavailableReason,
  required final List<OnlineMethod> methods,
  required final List<PayableInstallment> installments,
  required final Money? total,
  final List<OnlinePayment> inProgress = const [],
}) {
  static const _reasons = {
    'account_not_ready':
        'Votre agence n’a pas encore activé le paiement en ligne.',
    'nothing_due': 'Aucune échéance n’est à régler pour ce bail.',
    'payment_in_progress': 'Un paiement en ligne est déjà en cours pour ces échéances : reprenez-le ou annulez-le.',
    'provider_unavailable':
        'Le prestataire de paiement est momentanément indisponible.',
  };

  factory PaymentOptions.fromJson(Map<String, Object?> json) => PaymentOptions(
    available: Json.boolean(json, 'available'),
    unavailableReason: Json.stringOrNull(json, 'unavailable_reason'),
    methods: [
      for (final method in Json.strings(json, 'methods'))
        OnlineMethod.parse(method),
    ],
    installments: [
      for (final entry in Json.list(json['installments'], 'échéances payables'))
        PayableInstallment.fromJson(Json.object(entry, 'échéance payable')),
    ],
    total: Money.fromJsonOrNull(json, 'total'),
    inProgress: [
      for (final entry in Json.list(json['in_progress'], 'paiements en cours'))
        OnlinePayment.fromJson(Json.object(entry, 'paiement en cours')),
    ],
  );

  String get unavailableText =>
      (unavailableReason == 'payment_in_progress' && inProgress.isEmpty
          ? 'Un autre occupant du bail est en train de régler ces échéances.'
          : _reasons[unavailableReason]) ??
      'Le paiement en ligne n’est pas disponible pour le moment.';
}

class const OnlinePayment({
  required final String id,
  required final OnlinePaymentStatus status,
  required final OnlineMethod method,
  required final Money amount,
  required final List<String> installmentIds,
  required final DateTime createdAt,
  final Uri? redirectUrl,
  final DateTime? confirmedAt,
}) {
  factory OnlinePayment.fromJson(Map<String, Object?> json) {
    final redirect = Json.stringOrNull(json, 'redirect_url');
    return OnlinePayment(
      id: Json.string(json, 'id'),
      status: OnlinePaymentStatus.parse(Json.string(json, 'status')),
      method: OnlineMethod.parse(Json.string(json, 'method')),
      amount: Money.fromJson(json, 'amount'),
      installmentIds: Json.strings(json, 'installment_ids'),
      createdAt: Json.date(json, 'created_at'),
      redirectUrl: redirect == null ? null : Uri.tryParse(redirect),
      confirmedAt: Json.dateOrNull(json, 'confirmed_at'),
    );
  }
}
