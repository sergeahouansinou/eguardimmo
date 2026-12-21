import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../auth/viewmodels/session_viewmodel.dart';
import '../../../auth/widgets/require_sign_in.dart';
import '../../../notifications/widgets/notification_bell.dart';
import '../../../profiles/viewmodels/profiles_viewmodel.dart';
import '../../../profiles/widgets/profile_menu_button.dart';
import 'home_style.dart';

/// En-tête de l'accueil : nom du compte, accès aux profils et
/// aux notifications. Déconnecté, il propose la connexion.
class const HomeHeader({super.key, final String subtitle = defaultSubtitle})
    extends StatelessWidget {
  static const defaultSubtitle = 'Annonces à proximité';

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionViewModel>();
    final user = session.user;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        HomeLayout.headerGutter,
        0,
        HomeLayout.headerGutter,
        4,
      ),
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.name ?? 'SeBook',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            height: 20 / 15,
                            fontWeight: FontWeight.w600,
                            color: HomeColors.text,
                          ),
                        ),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 16 / 12,
                            color: HomeColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (session.state is SignedOut)
            const _SignInButton()
          else if (user != null)
            const _SpaceButton(),
          const NotificationBell(),
        ],
      ),
    );
  }
}

class const _SignInButton() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Se connecter',
      child: Semantics(
        button: true,
        label: 'Se connecter',
        excludeSemantics: true,
        child: Material(
          color: HomeColors.surface,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => requireSignIn(context),
            child: const SizedBox.square(
              dimension: 44,
              child: Icon(
                HomeIcons.account,
                size: 22,
                color: HomeColors.accentDark,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class const _SpaceButton() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final active = context.watch<ProfilesViewModel>().active;
    return Padding(
      padding: const EdgeInsets.only(left: 4, right: 2),
      child: Tooltip(
        message: 'Changer de profil',
        child: Semantics(
          button: true,
          label: 'Changer de profil, actuel : ${active.label}',
          excludeSemantics: true,
          child: Material(
            color: HomeColors.surface,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => openProfileMenu(context),
              child: const SizedBox.square(
                dimension: 44,
                child: Icon(
                  HomeIcons.space,
                  size: 20,
                  color: HomeColors.accentDark,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
