import '../../../../../../core/utils/json_reader.dart';

enum PaymentAccountStatus(final String key) {
  pending('pending'),
  ready('ready'),
  restricted('restricted');

  static PaymentAccountStatus parse(String key) => values.firstWhere(
    (value) => value.key == key,
    orElse: () => throw FormatException('État de compte inconnu : $key'),
  );
}

class const PaymentAccount({
  required final String provider,
  required final PaymentAccountStatus status,
  required final bool ready,
  final DateTime? onboardedAt,
  final String? onboardingUrl,
}) {
  factory PaymentAccount.fromJson(Map<String, Object?> json) => PaymentAccount(
    provider: Json.string(json, 'provider'),
    status: PaymentAccountStatus.parse(Json.string(json, 'status')),
    ready: Json.boolean(json, 'ready'),
    onboardedAt: Json.dateOrNull(json, 'onboarded_at'),
    onboardingUrl: Json.stringOrNull(json, 'onboarding_url'),
  );
}

/// Le serveur répond `data: null` tant qu'aucun compte n'a été ouvert.
class const PaymentAccountState(final PaymentAccount? account) {
  factory PaymentAccountState.fromBody(Object? body) {
    final data = Json.object(body, 'compte de paiement')['data'];
    return PaymentAccountState(
      data == null
          ? null
          : PaymentAccount.fromJson(Json.object(data, 'compte')),
    );
  }
}
