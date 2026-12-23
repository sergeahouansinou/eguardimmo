import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/router_manager.dart';
import '../../../core/services/app_clock.dart';
import '../../../core/widgets/planche/planche.dart';
import '../../account/widgets/account_scroll.dart';
import '../../account/widgets/planche_session_gate.dart';
import '../../profiles/viewmodels/profiles_viewmodel.dart';
import '../../profiles/widgets/profile_menu_button.dart';
import '../models/ownership_transfer.dart';
import '../viewmodels/ownership_transfer_viewmodel.dart';
import '../widgets/transfer_dock.dart';
import '../widgets/transfer_sheets.dart';
import '../widgets/transfer_summary.dart';

/// Maquette 35 : « Transfert de propriété ».
class const OwnershipTransferScreen({super.key}) extends StatelessWidget {
  static const title = 'Transfert de propriété';
  static const unavailable =
      'Votre espace n’est pas encore disponible. Réessayez dans un instant.';

  @override
  Widget build(BuildContext context) {
    return PlancheSessionGate(
      title: title,
      signedOutMessage: 'Connectez-vous pour répondre à ce transfert.',
      builder: (context, _) => const _TransferView(),
    );
  }
}

class const _TransferView() extends StatelessWidget {
  Future<void> _accept(
    BuildContext context,
    OwnershipTransferViewModel viewModel,
  ) async {
    final done = await showTransferAcceptSheet(
      context,
      onSubmit: viewModel.accept,
    );
    if (done && context.mounted) {
      showPlancheToast(context, 'L’agence vous appartient désormais.');
    }
  }

  Future<void> _refuse(
    BuildContext context,
    OwnershipTransferViewModel viewModel,
  ) async {
    final done = await showTransferRefuseSheet(
      context,
      onSubmit: viewModel.refuse,
    );
    if (done && context.mounted) {
      showPlancheToast(context, 'Transfert refusé.', warning: true);
    }
  }

  Future<void> _open(
    BuildContext context,
    ProfilesViewModel profiles,
    OwnershipTransfer transfer,
  ) async {
    final navigator = Navigator.of(context);
    await profiles.load();
    final id = 'org:${transfer.organizationId}';
    final matches = profiles.profiles.where((profile) => profile.id == id);
    if (matches.isEmpty) {
      if (context.mounted) {
        showPlancheToast(
          context,
          OwnershipTransferScreen.unavailable,
          warning: true,
        );
      }
      return;
    }
    final profile = matches.first;
    profiles.select(profile);
    RouterManager.go(navigator, homeOfProfile(profile.kind));
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<OwnershipTransferViewModel>();
    final profiles = context.read<ProfilesViewModel>();
    final transfer = viewModel.state.dataOrNull?.transfer;
    final dock = transfer == null
        ? null
        : transferDock(
            transfer,
            onAccept: () => _accept(context, viewModel),
            onRefuse: () => _refuse(context, viewModel),
            onOpen: () => _open(context, profiles, transfer),
          );
    return PlancheScaffold(
      title: OwnershipTransferScreen.title,
      dock: dock,
      body: PlancheLoadBody<TransferData>(
        state: viewModel.state,
        onRetry: viewModel.load,
        isEmpty: (data) => data.transfer == null,
        emptyBuilder: (_) => const PlancheEmpty(
          icon: PlancheIcons.house,
          title: 'Aucun transfert en attente',
          message: 'Quand le titulaire d’une agence vous proposera d’en reprendre la propriété, la demande apparaîtra ici.',
        ),
        builder: (context, data) => AccountScroll(
          hasDock: dock != null,
          onRefresh: viewModel.load,
          children: [
            TransferSummary(
              transfer: data.transfer!,
              now: context.read<AppClock>().now(),
            ),
          ],
        ),
      ),
    );
  }
}
