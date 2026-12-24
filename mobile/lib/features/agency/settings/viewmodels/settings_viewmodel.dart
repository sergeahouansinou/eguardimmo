import '../../../../core/state/async_view_model.dart';
import '../../organization/models/legal_identity.dart';
import '../../organization/services/organization_service.dart';
import '../../suppliers/viewmodels/parallel_reads.dart';
import '../models/billing_settings.dart';
import '../models/charges_settings.dart';
import '../models/deposit_settings.dart';
import '../models/general_settings.dart';
import '../models/irl_settings.dart';
import '../models/notification_settings.dart';
import '../models/settings_data.dart';
import '../models/settings_section.dart';
import '../services/settings_service.dart';

class SettingsViewModel(
  final SettingsService _settings,
  final OrganizationService _organization,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<SettingsData> {
  bool _busy = false;

  bool get busy => _busy;

  @override
  Future<SettingsData> fetch() async {
    final (bundle, snapshot) = await readBoth(
      _settings.load(organization),
      _organization.snapshot(organization),
    );
    return SettingsData(bundle: bundle, snapshot: snapshot);
  }

  /// Écrit d'abord l'identité légale puis le fuseau, enfin la section : une
  /// panne en route laisse les étapes déjà confirmées par le serveur à l'écran.
  Future<void> saveGeneral({
    required GeneralSettings settings,
    LegalIdentity? identity,
    String? timezone,
  }) => _guarded(() async {
    if (identity != null) {
      final saved = await _organization.saveLegalIdentity(
        organization,
        identity,
      );
      _update((data) => data.withLegalIdentity(saved));
    }
    if (timezone != null) {
      final updated = await _organization.updateTimezone(
        organization,
        timezone,
      );
      _update((data) => data.withOrganization(updated));
    }
    await _saveSection(SettingsSection.general, settings.toJson());
  });

  /// Les réglages de TVA des honoraires vivent dans l'identité légale.
  Future<void> saveBilling({
    required BillingSettings settings,
    LegalIdentity? identity,
  }) => _guarded(() async {
    if (identity != null) {
      final saved = await _organization.saveLegalIdentity(
        organization,
        identity,
      );
      _update((data) => data.withLegalIdentity(saved));
    }
    await _saveSection(SettingsSection.billing, settings.toJson());
  });

  Future<void> saveCharges(ChargesSettings settings) =>
      _guarded(() => _saveSection(SettingsSection.charges, settings.toJson()));

  Future<void> saveDeposit(DepositSettings settings) =>
      _guarded(() => _saveSection(SettingsSection.deposit, settings.toJson()));

  Future<void> saveIrl(IrlSettings settings) =>
      _guarded(() => _saveSection(SettingsSection.irl, settings.toJson()));

  Future<void> saveNotifications(NotificationSettings settings) => _guarded(
    () => _saveSection(SettingsSection.notifications, settings.toJson()),
  );

  Future<void> resetAll() => _guarded(() async {
    final bundle = await _settings.resetAll(organization);
    _update((data) => data.withBundle(bundle));
  });

  Future<void> _saveSection(
    SettingsSection section,
    Map<String, Object?> values,
  ) async {
    final entry = await _settings.save(organization, section, values);
    _update((data) => data.withBundle(data.bundle.withEntry(entry)));
  }

  void _update(SettingsData Function(SettingsData data) change) {
    final current = state.dataOrNull;
    if (current != null) replaceData(change(current));
  }

  Future<void> _guarded(Future<void> Function() action) async {
    _busy = true;
    notifySafely();
    try {
      await action();
    } finally {
      _busy = false;
      notifySafely();
    }
  }
}
