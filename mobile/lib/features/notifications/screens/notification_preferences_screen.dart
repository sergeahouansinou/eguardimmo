import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/state/idempotent_writes.dart';
import '../../../core/widgets/planche/planche.dart';
import '../../account/widgets/planche_session_gate.dart';
import '../models/notification_preferences.dart';
import '../viewmodels/preferences_viewmodel.dart';
import '../widgets/preference_group_row.dart';

/// Maquette 40 : « Préférences de notifications ».
class const NotificationPreferencesScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheSessionGate(
      title: 'Notifications',
      signedOutMessage: 'Connectez-vous pour régler vos notifications.',
      builder: (context, _) => const _Content(),
    );
  }
}

class const _Content() extends StatelessWidget {
  Future<void> _save(BuildContext context) async {
    final result = await context.read<PreferencesViewModel>().save();
    if (!context.mounted) return;
    switch (result) {
      case WriteDone():
        showPlancheToast(context, 'Préférences enregistrées');
      case WriteRefused() || WriteIgnored():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PreferencesViewModel>();
    final ready = viewModel.state.dataOrNull != null;
    return PlancheScaffold(
      title: 'Notifications',
      dock: ready
          ? PlancheDock(
              note: viewModel.dirty
                  ? 'Modifications non enregistrées'
                  : 'Tout est à jour',
              primary: PlancheButton(
                label: 'Enregistrer',
                loading: viewModel.saving,
                onPressed: viewModel.dirty ? () => _save(context) : null,
              ),
            )
          : null,
      body: PlancheLoadBody<NotificationPreferences>(
        state: viewModel.state,
        onRetry: viewModel.load,
        isEmpty: (data) => data.types.isEmpty,
        emptyBuilder: (_) => const PlancheEmpty(
          icon: PlancheIcons.bellSlash,
          title: 'Aucune notification réglable',
          message: 'Les réglages apparaîtront dès qu’une alerte existe.',
        ),
        builder: (context, data) => RefreshIndicator(
          onRefresh: viewModel.load,
          child: _Groups(viewModel: viewModel),
        ),
      ),
    );
  }
}

class const _Groups({required final PreferencesViewModel viewModel})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cell = MediaQuery.sizeOf(context).width < 340 ? 52.0 : 62.0;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        PlancheLayout.edge,
        4,
        PlancheLayout.edge,
        PlancheScaffold.bottomSpace(context, hasDock: true),
      ),
      children: [
        const Text(
          'Choisissez comment être prévenu pour chaque type d’événement. Le réglage s’applique à tous les événements du groupe.',
          style: PlancheText.t2,
        ),
        const SizedBox(height: PlancheLayout.gap),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 6, 0),
          child: Row(
            spacing: 8,
            children: [
              const Spacer(),
              for (final channel in NotificationChannel.values)
                SizedBox(
                  width: cell,
                  child: Text(
                    channel.label,
                    textAlign: TextAlign.center,
                    style: PlancheText.t3.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: PlancheLayout.gap),
        if (viewModel.failure case final failure?) ...[
          PlancheNote(
            text: failure,
            icon: PlancheIcons.exclamationmarkCircle,
            tone: PlancheTone.danger,
          ),
          const SizedBox(height: PlancheLayout.gap),
        ],
        PlancheList(
          children: [
            for (final group in viewModel.groups)
              PreferenceGroupRow(
                key: ValueKey(group.label),
                group: group,
                viewModel: viewModel,
                cellWidth: cell,
              ),
          ],
        ),
        const SizedBox(height: PlancheLayout.gap),
        const PlancheNote(
          icon: PlancheIcons.lockFill,
          text: 'Les canaux avec cadenas sont obligatoires : la trace d’un événement financier ou probant reste toujours dans l’application.',
        ),
        const SizedBox(height: PlancheLayout.gap),
        const PlancheNote(
          icon: PlancheIcons.infoCircle,
          text: 'Les notifications Mobile demandent l’autorisation de votre téléphone.',
        ),
      ],
    );
  }
}
