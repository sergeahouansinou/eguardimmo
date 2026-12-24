import '../../../../core/utils/json_reader.dart';
import 'billing_settings.dart';
import 'charges_settings.dart';
import 'deposit_settings.dart';
import 'general_settings.dart';
import 'irl_settings.dart';
import 'notification_settings.dart';
import 'settings_section.dart';

/// Une section telle que la sert `GET /org/{o}/settings` : `customized` est
/// faux tant que l'agence n'a rien enregistré (les valeurs sont celles du
/// serveur par défaut).
class const SettingsEntry({
  required final SettingsSection section,
  required final bool customized,
  required final Map<String, Object?> values,
}) {
  factory SettingsEntry.fromJson(Map<String, Object?> json) => SettingsEntry(
    section: SettingsSection.parse(Json.string(json, 'section')),
    customized: Json.boolean(json, 'customized'),
    values: Json.child(json, 'values'),
  );
}

/// Les six sections de réglages métier de l'organisation.
class const SettingsBundle({
  required final GeneralSettings general,
  required final BillingSettings billing,
  required final ChargesSettings charges,
  required final DepositSettings deposit,
  required final IrlSettings irl,
  required final NotificationSettings notifications,
  required final Set<SettingsSection> customized,
}) {
  factory SettingsBundle.fromEntries(List<SettingsEntry> entries) {
    SettingsEntry of(SettingsSection section) {
      final matches = entries.where((entry) => entry.section == section);
      if (matches.length != 1) {
        throw FormatException(
          '« ${section.wire} » : section absente ou en double',
        );
      }
      return matches.first;
    }

    return SettingsBundle(
      general: GeneralSettings.fromJson(of(SettingsSection.general).values),
      billing: BillingSettings.fromJson(of(SettingsSection.billing).values),
      charges: ChargesSettings.fromJson(of(SettingsSection.charges).values),
      deposit: DepositSettings.fromJson(of(SettingsSection.deposit).values),
      irl: IrlSettings.fromJson(of(SettingsSection.irl).values),
      notifications: NotificationSettings.fromJson(
        of(SettingsSection.notifications).values,
      ),
      customized: {
        for (final entry in entries)
          if (entry.customized) entry.section,
      },
    );
  }

  /// Remplace une section par la réponse du serveur.
  SettingsBundle withEntry(SettingsEntry entry) {
    final isCustomized = entry.customized;
    final next = {...customized}
      ..removeWhere((section) => section == entry.section);
    if (isCustomized) next.add(entry.section);
    return SettingsBundle(
      general: entry.section == SettingsSection.general
          ? GeneralSettings.fromJson(entry.values)
          : general,
      billing: entry.section == SettingsSection.billing
          ? BillingSettings.fromJson(entry.values)
          : billing,
      charges: entry.section == SettingsSection.charges
          ? ChargesSettings.fromJson(entry.values)
          : charges,
      deposit: entry.section == SettingsSection.deposit
          ? DepositSettings.fromJson(entry.values)
          : deposit,
      irl: entry.section == SettingsSection.irl
          ? IrlSettings.fromJson(entry.values)
          : irl,
      notifications: entry.section == SettingsSection.notifications
          ? NotificationSettings.fromJson(entry.values)
          : notifications,
      customized: next,
    );
  }
}
