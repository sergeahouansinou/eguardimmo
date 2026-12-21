import '../../../../core/utils/json_reader.dart';
import 'billing_subscription.dart';

class const Money({required final int amount, required final String currency}) {
  factory Money.fromJson(Map<String, Object?> json) => Money(
    amount: Json.integer(json, 'amount'),
    currency: Json.string(json, 'currency'),
  );
}

class const PlanEntitlement({
  required final String feature,
  required final bool enabled,
  required final int? limit,
}) {
  factory PlanEntitlement.fromJson(Map<String, Object?> json) =>
      PlanEntitlement(
        feature: Json.string(json, 'feature'),
        enabled: Json.boolean(json, 'enabled'),
        limit: Json.integerOrNull(json, 'limit'),
      );
}

class const BillingPlan({
  required final String code,
  required final String name,
  required final Money? monthly,
  required final Money? yearly,
  required final List<PlanEntitlement> entitlements,
}) {
  static final _code = RegExp(r'^[a-z0-9_-]{1,64}$');

  factory BillingPlan.fromJson(Map<String, Object?> json) {
    final monthly = Json.childOrNull(json, 'monthly');
    final yearly = Json.childOrNull(json, 'yearly');
    return BillingPlan(
      code: Json.string(json, 'code'),
      name: Json.string(json, 'name'),
      monthly: monthly == null ? null : Money.fromJson(monthly),
      yearly: yearly == null ? null : Money.fromJson(yearly),
      entitlements: [
        for (final entry in Json.list(json['entitlements'], 'entitlements'))
          PlanEntitlement.fromJson(Json.object(entry, 'fonction')),
      ],
    );
  }

  static bool isValidCode(String code) => _code.hasMatch(code);

  Money? priceFor(BillingInterval interval) => switch (interval) {
    BillingInterval.month => monthly,
    BillingInterval.year => yearly,
  };

  List<BillingInterval> get intervals => [
    for (final interval in BillingInterval.values)
      if (priceFor(interval) != null) interval,
  ];
}

class const PlansCatalog({
  required final List<BillingPlan> plans,
  required final String currency,
  required final bool onlinePayment,
}) {
  factory PlansCatalog.fromJson(Map<String, Object?> body) {
    final meta = Json.child(body, 'meta');
    return PlansCatalog(
      plans: [
        for (final entry in Json.dataList(body, 'formules'))
          BillingPlan.fromJson(Json.object(entry, 'formule')),
      ],
      currency: Json.string(meta, 'currency'),
      onlinePayment: Json.boolean(meta, 'online_payment'),
    );
  }
}
