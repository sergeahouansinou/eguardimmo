import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/router_manager.dart';
import '../../../core/state/load_state.dart';
import '../../../core/theme/brightness.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/planche/planche.dart';
import '../../profiles/models/app_profile.dart';
import '../../profiles/viewmodels/profiles_viewmodel.dart';
import '../../profiles/widgets/profile_menu_button.dart';
import '../widgets/spaces/space_choice_row.dart';

/// Maquette 54 : feuille « Espaces de travail ». L'espace public, puis chaque
/// espace du compte ; une agence suspendue refuse l'accès avec un message.
class const SpaceChoiceScreen({super.key}) extends StatelessWidget {
  static const suspendedMessage =
      'Cette agence est suspendue. Contactez le support.';

  void _open(BuildContext context, AppProfile profile) {
    if (profile.suspended) {
      showPlancheToast(
        context,
        suspendedMessage,
        warning: true,
        icon: PlancheIcons.lockFill,
        duration: const Duration(milliseconds: 2200),
      );
      return;
    }
    context.read<ProfilesViewModel>().select(profile);
    RouterManager.go(Navigator.of(context), homeOfProfile(profile.kind));
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ProfilesViewModel>();
    final state = viewModel.state;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.of(context).maybePop(),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: GestureDetector(
            onTap: () {},
            child: Container(
              margin: EdgeInsets.fromLTRB(10, 0, 10, 18 + bottom),
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * .92,
              ),
              decoration: BoxDecoration(
                color: PlancheColors.card,
                borderRadius: BorderRadius.circular(22),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x2E14202A),
                    blurRadius: 28,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _Handle(),
                    const _SheetHeader(),
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.only(top: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 8,
                          children: [
                            if (state is Failed<List<AppProfile>>)
                              PlancheErrorState(
                                message: state.message,
                                onRetry: viewModel.load,
                              ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: PlancheList(
                                children: [
                                  for (final profile in viewModel.profiles)
                                    SpaceChoiceRow(
                                      profile: profile,
                                      active: profile.id == viewModel.active.id,
                                      onTap: () => _open(context, profile),
                                    ),
                                ],
                              ),
                            ),
                            const _Actions(),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class const _Handle() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 7),
      child: Center(
        child: SizedBox(
          width: 36,
          height: 5,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: EgBrightness.pick(
                const Color(0xFFC4CFD1),
                EgTokens.darkBorderToggle,
              ),
              borderRadius: const BorderRadius.all(Radius.circular(3)),
            ),
          ),
        ),
      ),
    );
  }
}

class const _SheetHeader() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.only(top: 12, bottom: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: PlancheColors.line)),
      ),
      child: Row(
        spacing: 10,
        children: [
          const PlancheIconTile(icon: PlancheIcons.briefcaseFill),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                'Espaces de travail',
                style: PlancheText.h.copyWith(fontSize: 16, height: 22 / 16),
              ),
            ),
          ),
          PlancheIconButton(
            icon: PlancheIcons.xmark,
            label: 'Fermer',
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }
}

class const _Actions() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          PlancheGhostButton(
            label: 'Invitations en attente',
            icon: PlancheIcons.envelope,
            expanded: true,
            onPressed: () =>
                Navigator.of(context).pushNamed<Object?>(RouteName.invitations),
          ),
          PlancheButton(
            label: 'Créer une agence',
            icon: PlancheIcons.plus,
            onPressed: () =>
                Navigator.of(context)
                    .pushNamed<Object?>(RouteName.proDiscovery),
          ),
        ],
      ),
    );
  }
}
