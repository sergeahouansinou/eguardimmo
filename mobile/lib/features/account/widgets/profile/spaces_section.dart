import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/router_manager.dart';
import '../../../../core/state/load_state.dart';
import '../../../../core/widgets/planche/planche.dart';
import '../../../profiles/models/app_profile.dart';
import '../../../profiles/viewmodels/profiles_viewmodel.dart';
import '../../../profiles/widgets/profile_menu_button.dart';
import '../../utils/space_labels.dart';

/// « Mes espaces » de la maquette 31 : un espace par ligne, accès direct à son
/// accueil.
class const SpacesSection({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ProfilesViewModel>();
    final spaces = [
      for (final profile in viewModel.profiles)
        if (profile.kind != ProfileKind.traveler) profile,
    ];
    final failed = viewModel.state is Failed<List<AppProfile>>;
    final loading = viewModel.state.isLoading && spaces.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        PlancheSectionHeader(
          title: 'Mes espaces',
          action: PlancheTextButton(
            label: 'Changer',
            small: true,
            icon: PlancheIcons.chevronRight,
            onPressed: () =>
                Navigator.of(context).pushNamed<Object?>(RouteName.spaceChoice),
          ),
        ),
        if (failed)
          PlancheErrorState(
            message: (viewModel.state as Failed<List<AppProfile>>).message,
            onRetry: viewModel.load,
          )
        else if (loading)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(
              child: SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          )
        else if (spaces.isEmpty)
          const PlancheNote(
            text: 'Aucun espace professionnel, propriétaire ou locataire n’est rattaché à ce compte.',
            icon: PlancheIcons.infoCircle,
          )
        else
          PlancheList(
            children: [
              for (final profile in spaces)
                PlancheRow(
                  title: profile.label,
                  subtitle: SpaceLabels.subtitle(profile),
                  icon: _icon(profile),
                  iconTone: _tone(profile),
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

  static IconData _icon(AppProfile profile) => switch (profile.kind) {
    ProfileKind.agency => PlancheIcons.building2Fill,
    ProfileKind.owner => PlancheIcons.house,
    ProfileKind.tenant => PlancheIcons.docPerson,
    ProfileKind.traveler => PlancheIcons.person,
  };

  static PlancheTone _tone(AppProfile profile) => switch (profile.kind) {
    ProfileKind.tenant => PlancheTone.warning,
    _ => PlancheTone.info,
  };
}
