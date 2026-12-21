import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/router_manager.dart';
import '../../../auth/viewmodels/session_viewmodel.dart';
import '../../../auth/widgets/require_sign_in.dart';
import '../../../notifications/viewmodels/unread_count_viewmodel.dart';
import '../../../profiles/viewmodels/profiles_viewmodel.dart';
import '../../../profiles/widgets/profile_menu_button.dart';
import 'home_style.dart';

/// En-tête de l'accueil : pastille et nom du compte, accès aux profils et
/// aux notifications. Déconnecté, il propose la connexion.
class const HomeHeader({super.key}) extends StatelessWidget {
  static const subtitle = 'Annonces à proximité';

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
                spacing: 10,
                children: [
                  _Avatar(initials: _initials(user?.name ?? 'SeBook')),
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
                        const Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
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
            TextButton(
              onPressed: () => requireSignIn(context),
              child: const Text('Se connecter'),
            )
          else if (user != null) ...[
            const _SpaceButton(),
            const _BellButton(),
          ],
        ],
      ),
    );
  }

  static String _initials(String name) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    return words.take(2).map((w) => w.characters.first.toUpperCase()).join();
  }
}

class const _Avatar({required final String initials}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: 44,
        child: Stack(
          alignment: Alignment.center,
          children: [
            const SizedBox.expand(child: CustomPaint(painter: _RingPainter())),
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: HomeColors.accentTint,
                shape: BoxShape.circle,
              ),
              child: Text(
                initials,
                style: const TextStyle(
                  fontSize: 13,
                  height: 20 / 13,
                  fontWeight: FontWeight.w600,
                  color: HomeColors.accentDark,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class const _RingPainter() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(
      size.center(Offset.zero),
      20,
      Paint()
        ..color = HomeColors.surface
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) => false;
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

class const _BellButton() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final unread = context.watch<UnreadCountViewModel>().state.dataOrNull ?? 0;
    final navigator = Navigator.of(context);
    return Tooltip(
      message: 'Notifications',
      child: Semantics(
        button: true,
        label: unread > 0
            ? 'Notifications, $unread non lue${unread > 1 ? 's' : ''}'
            : 'Notifications',
        excludeSemantics: true,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => RouterManager.go(navigator, RouteName.notifications),
          child: SizedBox.square(
            dimension: 40,
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Icon(HomeIcons.bell, size: 22, color: HomeColors.text2),
                if (unread > 0)
                  Positioned(top: 7, right: 6, child: _Badge(count: unread)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class const _Badge({required final int count}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 16),
      height: 16,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: HomeColors.error,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: HomeColors.background, width: 2),
      ),
      child: Text(
        count > 99 ? '99+' : '$count',
        style: const TextStyle(
          fontSize: 11,
          height: 1,
          fontWeight: FontWeight.w600,
          color: HomeColors.white,
        ),
      ),
    );
  }
}
