import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/state/load_state.dart';
import '../../org_ui/ag_buttons.dart';
import '../../org_ui/ag_overlays.dart';
import '../../org_ui/ag_reg.dart';
import '../../org_ui/ag_style.dart';
import '../../team/widgets/team_root_page.dart';
import '../models/offer_summary.dart';
import '../models/settings_data.dart';
import '../viewmodels/settings_offer_viewmodel.dart';
import '../viewmodels/settings_viewmodel.dart';
import '../widgets/settings_icons.dart';
import '../widgets/settings_loader.dart';
import '../widgets/settings_save.dart';
import '../widgets/settings_summaries.dart';
import '../widgets/settings_tile.dart';

/// Planche 173 : les six sections de paramètres métier, la propriété et l'offre.
class const SettingsHubScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SettingsLoader(
    title: 'Paramètres agence',
    root: true,
    builder: (_, data) => _Hub(data: data),
  );
}

class const _Hub({required final SettingsData data}) extends StatelessWidget {
  Future<void> _open(BuildContext context, String route) async {
    await Navigator.pushNamed<Object?>(context, route);
    if (context.mounted) await context.read<SettingsViewModel>().load();
  }

  Future<void> _reset(BuildContext context) async {
    final viewModel = context.read<SettingsViewModel>();
    final confirmed = await showAgConfirm(
      context,
      title: 'Réinitialiser les paramètres',
      message: 'Cette action restaurera tous les paramètres aux valeurs par défaut. Continuer ?',
      confirmLabel: 'Réinitialiser',
      cancelLabel: 'Annuler',
      danger: true,
    );
    if (!confirmed || !context.mounted) return;
    final failure = await saveSettings(context, viewModel.resetAll);
    if (!context.mounted) return;
    agToast(
      context,
      failure ?? 'Paramètres réinitialisés',
      warning: failure != null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bundle = data.bundle;
    final offer = context.watch<SettingsOfferViewModel>();
    final busy = context.watch<SettingsViewModel>().busy;
    final summary = offer.state.dataOrNull;
    final now = context.read<AppClock>().now();
    return TeamRootPage(
      title: 'Paramètres agence',
      tabs: const SizedBox.shrink(),
      onRefresh: context.read<SettingsViewModel>().load,
      children: [
        const AgSection(title: 'Paramètres métier'),
        AgReg(
          padded: false,
          children: [
            SettingsTile(
              icon: SettingsIcons.general,
              title: 'Général',
              subtitle: SettingsSummaries.general(data),
              onTap: () => _open(context, RouteName.agencySettingsGeneral),
            ),
            SettingsTile(
              icon: SettingsIcons.billing,
              title: 'Quittances & Baux',
              subtitle: SettingsSummaries.billing(bundle.billing),
              onTap: () => _open(context, RouteName.agencySettingsBilling),
            ),
            SettingsTile(
              icon: SettingsIcons.irl,
              title: 'Révision IRL',
              subtitle: SettingsSummaries.irl(bundle.irl),
              onTap: () => _open(context, RouteName.agencySettingsIrl),
            ),
            SettingsTile(
              icon: SettingsIcons.charges,
              title: 'Charges',
              subtitle: SettingsSummaries.charges(bundle.charges),
              onTap: () => _open(context, RouteName.agencySettingsCharges),
            ),
            SettingsTile(
              icon: SettingsIcons.deposit,
              title: 'Dépôt de garantie',
              subtitle: SettingsSummaries.deposit(bundle.deposit),
              onTap: () => _open(context, RouteName.agencySettingsDeposit),
            ),
            SettingsTile(
              icon: SettingsIcons.notifications,
              title: 'Notifications',
              subtitle: SettingsSummaries.notifications(bundle.notifications),
              onTap: () =>
                  _open(context, RouteName.agencySettingsNotifications),
            ),
          ],
        ),
        const AgSection(title: 'Propriété et offre'),
        AgReg(
          padded: false,
          children: [
            SettingsTile(
              icon: SettingsIcons.transfer,
              title: 'Transférer la propriété',
              subtitle: _lookup(
                offer.state,
                summary == null ? null : SettingsSummaries.owner(summary.owner),
              ),
              onTap: () => _open(context, RouteName.agencyTransfer),
            ),
            SettingsTile(
              icon: SettingsIcons.subscription,
              title: 'Abonnement',
              subtitle: _lookup(
                offer.state,
                summary == null
                    ? null
                    : SettingsSummaries.subscription(summary.subscription, now),
              ),
              badge: summary == null
                  ? null
                  : SettingsSummaries.subscriptionBadge(summary.subscription),
              onTap: () => _open(context, RouteName.agencySubscription),
            ),
          ],
        ),
        AgTextButton(
          label: 'Réinitialiser les paramètres',
          danger: true,
          expanded: true,
          onPressed: data.canEdit && !busy ? () => _reset(context) : null,
        ),
        Text(
          'Les six sections reviennent à leurs valeurs par défaut. Abonnement et propriété restent inchangés.',
          textAlign: TextAlign.center,
          style: AgText.caption,
        ),
      ],
    );
  }

  static String _lookup(LoadState<OfferSummary> state, String? text) =>
      text ??
      switch (state) {
        Failed<OfferSummary>() => 'Indisponible pour le moment',
        _ => 'Chargement…',
      };
}
