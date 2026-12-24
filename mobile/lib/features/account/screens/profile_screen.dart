import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/config/app_config.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/routes/router_manager.dart';
import '../../../core/widgets/planche/planche.dart';
import '../../auth/models/app_user.dart';
import '../../auth/viewmodels/session_viewmodel.dart';
import '../utils/account_dates.dart';
import '../widgets/planche_session_gate.dart';
import '../widgets/profile/profile_identity_block.dart';
import '../widgets/profile/spaces_section.dart';

/// Maquette 31 : « Mon profil ».
class const ProfileScreen({
  super.key,
  final AppConfig config = AppConfig.current,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheSessionGate(
      title: 'Mon profil',
      signedOutMessage: 'Connectez-vous pour consulter votre profil.',
      builder: (context, user) => _ProfileBody(user: user, config: config),
    );
  }
}

class const _ProfileBody({
  required final AppUser user,
  required final AppConfig config,
}) extends StatelessWidget {
  void _open(BuildContext context, String route) =>
      Navigator.of(context).pushNamed<Object?>(route);

  Future<void> _signOut(BuildContext context) async {
    final confirmed = await showPlancheConfirm(
      context,
      title: 'Attention',
      message:
          'Vous êtes sur le point de vous déconnecter, voulez-vous continuer ?',
      confirmLabel: 'Oui, continuer',
      cancelLabel: 'Non',
    );
    if (!confirmed || !context.mounted) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final revoked = await context.read<SessionViewModel>().signOut();
    RouterManager.go(navigator, RouteName.explore);
    if (!revoked) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Déconnecté sur cet appareil, mais la révocation de la session n’a pas pu être confirmée.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PlancheScaffold(
      title: 'Mon profil',
      actions: [
        PlancheIconButton(
          icon: PlancheIcons.pencil,
          label: 'Modifier mon profil',
          tone: PlancheIconTone.ok,
          onPressed: () => _open(context, RouteName.accountProfileEdit),
        ),
      ],
      children: [
        ProfileIdentityBlock(user: user),
        const PlancheSectionHeader(title: 'Informations'),
        PlancheList(
          children: [
            PlancheRow(
              overline: 'E-mail',
              title: user.email,
              icon: PlancheIcons.envelope,
              ellipsize: true,
            ),
            PlancheRow(
              overline: 'Téléphone',
              title: user.phone ?? 'Non renseigné',
              icon: PlancheIcons.phone,
            ),
            PlancheRow(
              overline: 'Connexion précédente',
              title: user.previousLoginAt == null
                  ? 'Aucune connexion précédente'
                  : AccountDates.login(user.previousLoginAt!),
              icon: PlancheIcons.clock,
            ),
          ],
        ),
        const SpacesSection(),
        const PlancheSectionHeader(title: 'Compte'),
        PlancheList(
          children: [
            PlancheRow(
              title: 'Modifier',
              icon: PlancheIcons.pencil,
              onTap: () => _open(context, RouteName.accountProfileEdit),
            ),
            PlancheRow(
              title: 'Sécurité et connexion',
              icon: PlancheIcons.shieldLefthalfFill,
              onTap: () => _open(context, RouteName.accountSecurity),
            ),
            PlancheRow(
              title: 'Déconnexion',
              icon: PlancheIcons.squareArrowRight,
              danger: true,
              onTap: () => _signOut(context),
            ),
            PlancheRow(
              title: 'Supprimer mon compte',
              icon: PlancheIcons.trash,
              danger: true,
              onTap: () => _open(context, RouteName.accountDeletion),
            ),
          ],
        ),
        Text(
          'v${config.appVersion}',
          textAlign: TextAlign.center,
          style: PlancheText.t3,
        ),
      ],
    );
  }
}
