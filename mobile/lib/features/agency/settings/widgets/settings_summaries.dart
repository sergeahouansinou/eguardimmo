import '../../subscription/models/billing_subscription.dart';
import '../models/billing_settings.dart';
import '../models/charges_settings.dart';
import '../models/deposit_settings.dart';
import '../models/irl_settings.dart';
import '../models/notification_settings.dart';
import '../models/offer_summary.dart';
import '../models/settings_data.dart';
import 'settings_format.dart';

/// Sous-titres des lignes du hub : l'état courant de chaque section.
abstract final class SettingsSummaries() {
  static String general(SettingsData data) =>
      '${data.organization.country} · ${data.legalIdentity?.legalForm ?? 'Forme juridique non définie'}';

  static String billing(BillingSettings settings) =>
      '${settings.paymentDays} j · retard ${SettingsFormat.rate(settings.lateRateBasisPoints)} %';

  static String irl(IrlSettings settings) {
    if (!settings.enabled) return 'Désactivée';
    final year = settings.referenceYear;
    final index = settings.indexHundredths;
    return [
      'T${settings.referenceQuarter}${year == null ? '' : ' $year'}',
      if (index != null) 'indice ${SettingsFormat.index(index)}',
    ].join(' · ');
  }

  static String charges(ChargesSettings settings) {
    final regularization = settings.regularizationEnabled
        ? 'régularisation en ${ChargesSettings.monthNames[settings.regularizationMonth - 1].toLowerCase()}'
        : 'régularisation désactivée';
    return '${settings.provisionMode.label} · $regularization';
  }

  static String deposit(DepositSettings settings) =>
      '${settings.capMonths} mois · retour ${settings.returnDaysCompliant} j / ${settings.returnDaysDamaged} j';

  static String notifications(NotificationSettings settings) => [
    '${settings.dueDaysBefore} j avant',
    if (settings.channel(NotificationChannel.email)) 'e-mail',
    if (settings.channel(NotificationChannel.push)) 'mobile',
  ].join(' · ');

  static String owner(Lookup<String> owner) => switch (owner) {
    Found<String>(:final value) => 'Propriétaire : $value',
    Absent<String>() => 'Propriétaire introuvable',
    Unavailable<String>() => 'Propriétaire indisponible pour le moment',
  };

  static String subscription(
    Lookup<BillingSubscription> subscription,
    DateTime now,
  ) => switch (subscription) {
    Found<BillingSubscription>(:final value) => _plan(value, now),
    Absent<BillingSubscription>() => 'Aucun abonnement',
    Unavailable<BillingSubscription>() =>
      'Abonnement indisponible pour le moment',
  };

  /// « Essai » seulement pendant la période d'essai.
  static String? subscriptionBadge(Lookup<BillingSubscription> subscription) =>
      switch (subscription) {
        Found<BillingSubscription>(:final value)
            when value.status == SubscriptionStatus.trialing =>
          SubscriptionStatus.trialing.label,
        _ => null,
      };

  static String _plan(BillingSubscription subscription, DateTime now) {
    final end = subscription.trialEndsAt;
    if (subscription.status != SubscriptionStatus.trialing || end == null) {
      return {subscription.planName, subscription.status.label}.join(' · ');
    }
    final days = (end.toLocal().difference(now).inHours / 24).ceil().clamp(
      0,
      366,
    );
    return 'Essai complet · $days ${days > 1 ? 'jours restants' : 'jour restant'}';
  }
}
