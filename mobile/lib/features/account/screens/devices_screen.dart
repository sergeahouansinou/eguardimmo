import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/reauth/guarded_write.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/services/app_clock.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/inline_message.dart';
import '../../../core/widgets/register_row.dart';
import '../../../core/widgets/ruled.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../../auth/widgets/session_gate.dart';
import '../models/security_overview.dart';
import '../viewmodels/devices_viewmodel.dart';

class const DevicesScreen({super.key}) extends StatefulWidget {
  @override
  State<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState() extends State<DevicesScreen> {
  String? _failure;

  void _announce(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _revoke(DevicesViewModel viewModel, MobileDevice device) async {
    final confirmed = await confirmAction(
      context,
      title: 'Déconnecter cet appareil ?',
      message:
          '« ${device.name} » devra se reconnecter pour accéder à votre compte.',
      confirmLabel: 'Déconnecter',
      keepLabel: 'Annuler',
    );
    if (!confirmed || !mounted) return;
    setState(() => _failure = null);
    final outcome = await guardedWrite<bool>(context, () async {
      await viewModel.revoke(device);
      return true;
    });
    if (!mounted) return;
    switch (outcome) {
      case GuardedDone():
        _announce('Appareil déconnecté.');
      case GuardedRefused(:final message):
        setState(() => _failure = message);
      case GuardedCancelled():
        break;
    }
  }

  Future<void> _revokeOthers(DevicesViewModel viewModel) async {
    final confirmed = await confirmAction(
      context,
      title: 'Déconnecter les autres appareils ?',
      message: 'Tous les appareils sauf celui-ci devront se reconnecter.',
      confirmLabel: 'Tout déconnecter',
      keepLabel: 'Annuler',
    );
    if (!confirmed || !mounted) return;
    setState(() => _failure = null);
    final outcome = await guardedWrite<int>(
      context,
      viewModel.revokeOthers,
      reauth: true,
    );
    if (!mounted) return;
    switch (outcome) {
      case GuardedDone<int>(:final value?):
        _announce(
          value == 0
              ? 'Aucun autre appareil n’était connecté.'
              : '$value appareil(s) déconnecté(s).',
        );
      case GuardedRefused(:final message):
        setState(() => _failure = message);
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<DevicesViewModel>();
    final now = context.read<AppClock>().now();
    return SubPageScaffold(
      title: 'Appareils connectés',
      fallbackRoute: RouteName.accountSecurity,
      body: SessionGate(
        signedOutMessage: 'Connectez-vous pour gérer vos appareils.',
        builder: (context, _) => RefreshIndicator(
          onRefresh: viewModel.load,
          child: AsyncBody<List<MobileDevice>>(
            skeleton: SkeletonKind.list,
            state: viewModel.state,
            onRetry: viewModel.load,
            isEmpty: (items) => items.isEmpty,
            emptyMessage: 'Aucun appareil n’est connecté.',
            builder: (context, devices) => ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.screenGutter),
              children: [
                if (_failure case final message?) ...[
                  InlineMessage(message: message),
                  const SizedBox(height: AppSpacing.md),
                ],
                for (var i = 0; i < devices.length; i++)
                  RuledItem(
                    position: RuledPosition.of(i, devices.length),
                    child: RegisterRow(
                      icon: Icons.smartphone_rounded,
                      title: devices[i].name,
                      subtitle: devices[i].lastUsedAt == null
                          ? 'Jamais utilisé'
                          : 'Dernière activité ${Formatters.shortDateTime(devices[i].lastUsedAt!, now: now)}',
                      status: devices[i].current
                          ? const StatusPill(
                              label: 'Cet appareil',
                              tone: PillTone.success,
                            )
                          : null,
                      note: devices[i].expiresAt == null
                          ? null
                          : 'Expire le ${Formatters.dateLong(devices[i].expiresAt!)}',
                      onTap: devices[i].current || viewModel.busy
                          ? null
                          : () => _revoke(viewModel, devices[i]),
                    ),
                  ),
                const SizedBox(height: AppSpacing.lg),
                if (devices.any((device) => !device.current))
                  AppButton(
                    label: 'Déconnecter les autres appareils',
                    style: AppButtonStyle.dangerOutline,
                    expanded: true,
                    loading: viewModel.busy,
                    onPressed: () => _revokeOthers(viewModel),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
