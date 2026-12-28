import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../auth/viewmodels/session_viewmodel.dart';
import '../../../auth/widgets/require_sign_in.dart';
import '../../../notifications/widgets/notification_bell.dart';
import '../../../profiles/viewmodels/profiles_viewmodel.dart';
import '../../../profiles/widgets/profile_menu_button.dart';
import 'home_style.dart';

/// En-tête de l'accueil : nom du compte, accès aux profils et
/// aux notifications. Déconnecté, il propose la connexion. [onDark] : textes
/// et icônes clairs, pour un en-tête posé sur un fond sombre (vidéos).
class const HomeHeader({
  super.key,
  final String subtitle = defaultSubtitle,
  final bool onDark = false,
  final Widget? action,
}) extends StatelessWidget {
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
                          style: TextStyle(
                            fontSize: 15,
                            height: 20 / 15,
                            fontWeight: FontWeight.w600,
                            color: onDark
                                ? HomeColors.onAccent
                                : HomeColors.text,
                          ),
                        ),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            height: 16 / 12,
                            color: onDark ? _onDarkMuted : HomeColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          ?action,
          if (session.state is SignedOut)
            _SignInButton(onDark: onDark)
          else if (user != null)
            _SpaceButton(onDark: onDark),
          NotificationBell(
            color: onDark ? HomeColors.onAccent : HomeColors.text2,
          ),
        ],
      ),
    );
  }
}

const _onDarkMuted = Color.fromRGBO(255, 255, 255, .75);
const _onDarkSurface = Color.fromRGBO(255, 255, 255, .16);

class const _SignInButton({required final bool onDark})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Se connecter',
      child: Semantics(
        button: true,
        label: 'Se connecter',
        excludeSemantics: true,
        child: Material(
          color: onDark ? _onDarkSurface : HomeColors.surface,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => requireSignIn(context),
            child: SizedBox.square(
              dimension: 44,
              child: Icon(
                HomeIcons.account,
                size: 22,
                color: onDark ? HomeColors.onAccent : HomeColors.accentDark,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class const _SpaceButton({required final bool onDark}) extends StatelessWidget {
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
            color: onDark ? _onDarkSurface : HomeColors.surface,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => openProfileMenu(context),
              child: SizedBox.square(
                dimension: 44,
                child: Icon(
                  HomeIcons.space,
                  size: 20,
                  color: onDark ? HomeColors.onAccent : HomeColors.accentDark,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
