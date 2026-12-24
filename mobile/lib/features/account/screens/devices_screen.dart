import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/reauth/guarded_write.dart';
import '../../../core/services/app_clock.dart';
import '../../../core/widgets/planche/planche.dart';
import '../models/security_overview.dart';
import '../services/account_service.dart';
import '../utils/account_dates.dart';
import '../viewmodels/devices_viewmodel.dart';
import '../widgets/account_scroll.dart';
import '../widgets/planche_session_gate.dart';
import '../widgets/proof/account_proof.dart';
import '../widgets/security/device_icon.dart';

/// Maquette 46 : « Sessions actives ».
class const DevicesScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheSessionGate(
      title: 'Sessions actives',
      signedOutMessage: 'Connectez-vous pour voir vos sessions.',
      builder: (context, _) => const _DevicesView(),
    );
  }
}

class const _DevicesView() extends StatelessWidget {
  Future<void> _revoke(
    BuildContext context,
    DevicesViewModel viewModel,
    MobileDevice device,
  ) async {
    final outcome = await guardedWrite<bool>(context, () async {
      await viewModel.revoke(device);
      return true;
    });
    if (!context.mounted) return;
    _report(context, outcome, 'Appareil déconnecté');
  }

  Future<void> _revokeOthers(
    BuildContext context,
    DevicesViewModel viewModel,
    int count,
  ) async {
    final confirmed = await showPlancheDialog<bool>(
      context,
      title: 'Déconnecter les appareils',
      message: count == 1
          ? '1 appareil sera déconnecté. Vous resterez connecté sur cet appareil.'
          : '$count appareils seront déconnectés. Vous resterez connecté sur cet appareil.',
      icon: PlancheIcons.exclamationmarkTriangle,
      iconTone: PlancheTone.danger,
      actions: [
        Builder(
          builder: (dialog) => PlancheTextButton(
            label: 'Annuler',
            tone: PlancheTextTone.neutral,
            onPressed: () => Navigator.of(dialog).pop(false),
          ),
        ),
        Builder(
          builder: (dialog) => PlancheTextButton(
            label: 'Déconnecter',
            tone: PlancheTextTone.danger,
            onPressed: () => Navigator.of(dialog).pop(true),
          ),
        ),
      ],
    );
    if (confirmed != true || !context.mounted) return;
    final outcome = await AccountProof(context.read<AccountService>())
        .run<int>(context, viewModel.revokeOthers);
    if (!context.mounted) return;
    _report(context, outcome, 'Autres appareils déconnectés');
  }

  void _report(BuildContext context, GuardedOutcome outcome, String done) {
    switch (outcome) {
      case GuardedDone():
        showPlancheToast(context, done);
      case GuardedRefused(:final message):
        showPlancheToast(context, message, warning: true);
      case GuardedCancelled():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<DevicesViewModel>();
    final devices = viewModel.state.dataOrNull;
    final others = devices?.where((device) => !device.current).length ?? 0;
    return PlancheScaffold(
      title: 'Sessions actives',
      dock: others > 0
          ? PlancheDock(
              primary: PlancheButton(
                label: 'Déconnecter tous les autres appareils',
                loading: viewModel.busy,
                onPressed: () => _revokeOthers(context, viewModel, others),
              ),
            )
          : null,
      body: PlancheLoadBody<List<MobileDevice>>(
        state: viewModel.state,
        onRetry: viewModel.load,
        emptyBuilder: (_) => const SizedBox.shrink(),
        builder: (context, devices) => AccountScroll(
          hasDock: others > 0,
          onRefresh: viewModel.load,
          children: [
            const PlancheNote(
              text: 'Ces appareils sont connectés à votre compte. Déconnectez ceux que vous ne reconnaissez pas, puis changez votre mot de passe.',
              icon: PlancheIcons.infoCircle,
            ),
            PlancheList(
              children: [
                for (final device in devices)
                  _DeviceCard(
                    device: device,
                    now: context.read<AppClock>().now(),
                    busy: viewModel.busy,
                    onRevoke: () => _revoke(context, viewModel, device),
                  ),
              ],
            ),
            if (others == 0)
              const PlancheEmpty(
                icon: PlancheIcons.checkmarkShield,
                title: 'Aucune autre session active',
                message: 'Seul cet appareil est connecté à votre compte.',
              ),
          ],
        ),
      ),
    );
  }
}

class const _DeviceCard({
  required final MobileDevice device,
  required final DateTime now,
  required final bool busy,
  required final VoidCallback onRevoke,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final created = device.createdAt;
    final expires = device.expiresAt;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            spacing: 12,
            children: [
              PlancheIconTile(
                icon: deviceIcon(device.name),
                tone: device.current ? PlancheTone.info : PlancheTone.neutral,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      device.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: PlancheText.t1,
                    ),
                    Text(
                      AccountDates.lastSeen(
                        device.lastUsedAt,
                        current: device.current,
                        now: now,
                      ),
                      style: PlancheText.t2,
                    ),
                  ],
                ),
              ),
              if (device.current)
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width * .34,
                  ),
                  child: const PlancheBadge(
                    label: 'Cet appareil',
                    tone: PlancheTone.ok,
                  ),
                ),
            ],
          ),
          if (created != null)
            PlancheKeyValue(
              label: 'Connecté le',
              value: AccountDates.day(created),
            ),
          if (expires != null)
            PlancheKeyValue(
              label: 'Session valable jusqu’au',
              value: AccountDates.day(expires),
            ),
          if (!device.current)
            PlancheButton(
              label: 'Déconnecter cet appareil',
              tone: PlancheButtonTone.danger,
              expanded: true,
              onPressed: busy ? null : onRevoke,
            ),
        ],
      ),
    );
  }
}
