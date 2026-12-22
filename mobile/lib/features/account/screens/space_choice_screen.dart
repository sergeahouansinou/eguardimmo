import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/router_manager.dart';
import '../../../core/state/load_state.dart';
import '../../../core/widgets/planche/planche.dart';
import '../../profiles/models/app_profile.dart';
import '../../profiles/viewmodels/profiles_viewmodel.dart';
import '../../profiles/widgets/profile_menu_button.dart';
import '../utils/space_labels.dart';

/// Destination de « Changer » (maquette 31) en attendant la planche 54 : la
/// liste des espaces du compte, l'espace actif coché.
class const SpaceChoiceScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ProfilesViewModel>();
    final state = viewModel.state;
    return PlancheScaffold(
      title: 'Choisir un espace',
      onRefresh: viewModel.load,
      children: [
        if (state is Failed<List<AppProfile>>)
          PlancheErrorState(message: state.message, onRetry: viewModel.load),
        PlancheList(
          children: [
            for (final profile in viewModel.profiles)
              PlancheRow(
                title: profile.label,
                subtitle: SpaceLabels.subtitle(profile),
                icon: _icon(profile.kind),
                trailing: profile.id == viewModel.active.id
                    ? const Icon(
                        PlancheIcons.checkmark,
                        size: 20,
                        color: PlancheColors.accent,
                      )
                    : null,
                showChevron: profile.id != viewModel.active.id,
                ellipsize: true,
                onTap: () {
                  viewModel.select(profile);
                  RouterManager.go(
                    Navigator.of(context),
                    homeOfProfile(profile.kind),
                  );
                },
              ),
          ],
        ),
      ],
    );
  }

  static IconData _icon(ProfileKind kind) => switch (kind) {
    ProfileKind.agency => PlancheIcons.building2Fill,
    ProfileKind.owner => PlancheIcons.house,
    ProfileKind.tenant => PlancheIcons.docPerson,
    ProfileKind.traveler => PlancheIcons.person,
  };
}
