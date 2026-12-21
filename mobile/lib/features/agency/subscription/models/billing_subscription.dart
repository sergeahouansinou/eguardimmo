import '../../../../core/utils/json_reader.dart';
import '../../../../core/widgets/status_pill.dart';

enum SubscriptionStatus(
  final String wire,
  final String label,
  final PillTone tone,
) {
  trialing('trialing', 'Essai', PillTone.info),
  free('free', 'Gratuit', PillTone.neutral),
  active('active', 'Actif', PillTone.success),
  pastDue('past_due', 'Impayé', PillTone.danger),
  cancelling('cancelling', 'Résiliation programmée', PillTone.warning),
  ended('ended', 'Terminé', PillTone.neutral);

  static SubscriptionStatus parse(String wire) {
    for (final status in values) {
      if (status.wire == wire) return status;
    }
    throw FormatException('« status » : valeur inconnue « $wire »');
  }
}

enum BillingInterval(final String wire, final String label, final String unit) {
  month('month', 'Mensuelle', 'mois'),
  year('year', 'Annuelle', 'an');

  static BillingInterval? parse(String? wire) {
    if (wire == null) return null;
    for (final interval in values) {
      if (interval.wire == wire) return interval;
    }
    throw FormatException('« billing_interval » : valeur inconnue « $wire »');
  }
}

class const BillingSubscription({
  required final String planCode,
  required final String planName,
  required final SubscriptionStatus status,
  required final DateTime? trialEndsAt,
  required final DateTime? periodStart,
  required final DateTime? periodEnd,
  required final String currency,
  required final BillingInterval? interval,
  required final bool cancelAtPeriodEnd,
  required final bool paid,
}) {
  factory BillingSubscription.fromJson(Map<String, Object?> json) {
    final plan = Json.child(json, 'plan');
    return BillingSubscription(
      planCode: Json.string(plan, 'code'),
      planName: Json.string(plan, 'name'),
      status: SubscriptionStatus.parse(Json.string(json, 'status')),
      trialEndsAt: Json.dateOrNull(json, 'trial_ends_at'),
      periodStart: Json.dateOrNull(json, 'current_period_start'),
      periodEnd: Json.dateOrNull(json, 'current_period_end'),
      currency: Json.string(json, 'currency'),
      interval: BillingInterval.parse(
        Json.stringOrNull(json, 'billing_interval'),
      ),
      cancelAtPeriodEnd: Json.boolean(json, 'cancel_at_period_end'),
      paid: Json.boolean(json, 'paid'),
    );
  }

  bool get firstPurchase =>
      !paid &&
      (status == SubscriptionStatus.free ||
          status == SubscriptionStatus.trialing);

  bool get hasBillingAccount =>
      status == SubscriptionStatus.active ||
      status == SubscriptionStatus.pastDue ||
      status == SubscriptionStatus.cancelling;

  bool get canChangePlan =>
      paid &&
      (status == SubscriptionStatus.active ||
          status == SubscriptionStatus.cancelling);

  bool get canCancel =>
      status == SubscriptionStatus.active && !cancelAtPeriodEnd;

  bool get canResume =>
      status == SubscriptionStatus.cancelling || (paid && cancelAtPeriodEnd);
}
