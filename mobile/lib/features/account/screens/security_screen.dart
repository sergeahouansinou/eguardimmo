import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/reauth/guarded_write.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/services/app_clock.dart';
import '../../../core/widgets/planche/planche.dart';
import '../models/security_level.dart';
import '../models/security_overview.dart';
import '../utils/account_dates.dart';
import '../viewmodels/security_viewmodel.dart';
import '../widgets/account_scroll.dart';
import '../widgets/planche_session_gate.dart';
import '../widgets/security/device_icon.dart';
import '../widgets/security/security_level_card.dart';

/// Maquette 43 : « Sécurité ».
class const SecurityScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheSessionGate(
      title: 'Sécurité',
      signedOutMessage: 'Connectez-vous pour gérer votre sécurité.',
      builder: (context, _) => const _SecurityView(),
    );
  }
}

class const _SecurityView() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<SecurityViewModel>();
    return PlancheScaffold(
      title: 'Sécurité',
      body: PlancheLoadBody<SecuritySnapshot>(
        state: viewModel.state,
        onRetry: viewModel.load,
        emptyBuilder: (_) => const SizedBox.shrink(),
        builder: (context, snapshot) => AccountScroll(
          onRefresh: viewModel.load,
          children: _blocks(context, viewModel, snapshot),
        ),
      ),
    );
  }

  List<Widget> _blocks(
    BuildContext context,
    SecurityViewModel viewModel,
    SecuritySnapshot snapshot,
  ) {
    final overview = snapshot.overview;
    final activity = snapshot.activity;
    final others = snapshot.devices.where((device) => !device.current);
    final now = context.read<AppClock>().now();
    final shown = snapshot.devices.take(3).toList();
    Future<void> open(String route) async {
      await Navigator.of(context).pushNamed<Object?>(route);
      if (context.mounted) unawaited(viewModel.load());
    }

    return [
      SecurityLevelCard(level: SecurityLevel.of(overview, activity)),
      if (activity.failedAttempts > 0)
        PlancheNote(
          text:
              '${activity.failedAttempts} tentative(s) de connexion échouée(s) ces 30 derniers jours.',
          icon: PlancheIcons.exclamationmarkTriangleFill,
          tone: PlancheTone.warning,
        ),
      const PlancheSectionHeader(title: 'Connexion'),
      PlancheList(
        children: [
          PlancheRow(
            title: 'Mot de passe',
            subtitle: overview.hasPassword
                ? 'Changer mon mot de passe'
                : 'Définir mon mot de passe',
            icon: PlancheIcons.lock,
            onTap: () => open(RouteName.accountPassword),
          ),
          PlancheRow(
            title: 'Double authentification',
            subtitle: 'Application d’authentification',
            icon: PlancheIcons.qrcode,
            badge: PlancheBadge(
              label: overview.twoFactor.enabled ? 'Activée' : 'Désactivée',
              tone: overview.twoFactor.enabled
                  ? PlancheTone.ok
                  : PlancheTone.warning,
            ),
            showChevron: true,
            onTap: () => open(RouteName.accountTwoFactor),
          ),
        ],
      ),
      const PlancheSectionHeader(title: 'Comptes liés'),
      PlancheList(
        children: [
          for (final account in overview.linkedAccounts)
            PlancheRow(
              title: account.label,
              subtitle: account.linked
                  ? 'Lié · ${account.email ?? account.label}'
                  : 'Non lié',
              icon: PlancheIcons.link,
              iconTone: account.linked ? PlancheTone.info : PlancheTone.neutral,
              ellipsize: true,
            ),
        ],
      ),
      PlancheSectionHeader(
        title: 'Appareils connectés',
        action: PlancheTextButton(
          label: 'Voir tout',
          small: true,
          onPressed: () => open(RouteName.accountDevices),
        ),
      ),
      PlancheList(
        children: [
          for (final device in shown)
            _DeviceRow(
              device: device,
              now: now,
              onRevoke: () => _revoke(context, viewModel, device),
            ),
          if (others.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 14, vertical: 16),
              child: Text(
                'Aucun autre appareil connecté.',
                style: PlancheText.t2,
              ),
            ),
        ],
      ),
      const PlancheNote(
        text: 'Changer votre mot de passe déconnecte automatiquement tous les autres appareils.',
        icon: PlancheIcons.infoCircle,
      ),
      const PlancheSectionHeader(title: 'Zone sensible'),
      PlancheList(
        children: [
          PlancheRow(
            title: 'Supprimer mon compte',
            subtitle: 'Action irréversible',
            icon: PlancheIcons.trash,
            danger: true,
            onTap: () => open(RouteName.accountDeletion),
          ),
        ],
      ),
    ];
  }

  Future<void> _revoke(
    BuildContext context,
    SecurityViewModel viewModel,
    MobileDevice device,
  ) async {
    final outcome = await guardedWrite<bool>(context, () async {
      await viewModel.revokeDevice(device);
      return true;
    });
    if (!context.mounted) return;
    switch (outcome) {
      case GuardedDone():
        showPlancheToast(context, 'Appareil déconnecté');
      case GuardedRefused(:final message):
        showPlancheToast(context, message, warning: true);
      case GuardedCancelled():
        break;
    }
  }
}

class const _DeviceRow({
  required final MobileDevice device,
  required final DateTime now,
  required final VoidCallback onRevoke,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final stacked = MediaQuery.textScalerOf(context).scale(14) > 21;
    final action = device.current
        ? null
        : PlancheTextButton(
            label: 'Déconnecter',
            tone: PlancheTextTone.danger,
            small: true,
            semanticLabel: 'Déconnecter ${device.name}',
            onPressed: onRevoke,
          );
    final row = PlancheRow(
      title: device.name,
      subtitle: AccountDates.lastSeen(
        device.lastUsedAt,
        current: device.current,
        now: now,
      ),
      icon: deviceIcon(device.name),
      iconTone: device.current ? PlancheTone.info : PlancheTone.neutral,
      ellipsize: true,
      badge: device.current
          ? const PlancheBadge(label: 'Cet appareil', tone: PlancheTone.ok)
          : null,
      trailing: stacked ? null : action,
    );
    if (!stacked || action == null) return row;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row,
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.only(right: 14, bottom: 6),
            child: action,
          ),
        ),
      ],
    );
  }
}
